import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import 'player_controller.dart';

/// 桌面播放会话：统一持有剧集列表、播放状态与控制操作。
///
/// 普通模式与全屏模式共享同一会话，避免重复订阅播放器流或重复切集；
/// 位置流做 200ms 节流并只通知局部控件，避免高频 setState 抖动。
class PlayerSession extends ChangeNotifier {
  PlayerSession({
    required this.controller,
    required this.repository,
    required String id,
    required int ep,
  })  : _id = id,
        _ep = ep {
    _subscribe();
  }

  final DesktopPlayerController controller;
  final HuangguoRepository? repository;

  /// 仅在剧集/标题/当前集/面板开关等低频数据变化时通知。
  final ChangeNotifier _metadata = ChangeNotifier();
  Listenable get metadataListenable => _metadata;

  String _id;
  int _ep;
  VideoDetail? _detail;
  List<EpisodeItem> _episodes = const <EpisodeItem>[];
  bool _detailLoading = false;
  bool _loading = false;
  bool _buffering = false;
  bool _playing = false;
  bool _autoNext = true;
  bool _panelOpen = false;
  double _speed = 1.0;
  double _volume = 1.0;
  bool _muted = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double? _scrubFraction;
  String? _error;
  bool _disposed = false;
  int _playToken = 0;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<String>? _errorSub;

  String get id => _id;
  int get ep => _ep;
  VideoDetail? get detail => _detail;
  List<EpisodeItem> get episodes => _episodes;
  bool get detailLoading => _detailLoading;
  bool get loading => _loading;
  bool get buffering => _buffering;
  bool get playing => _playing;
  bool get autoNext => _autoNext;
  bool get panelOpen => _panelOpen;
  double get speed => _speed;
  double get volume => _volume;
  bool get muted => _muted;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get error => _error;

  /// 拖动进度条时的预览时间。
  Duration get displayPosition => _scrubFraction == null
      ? _position
      : Duration(milliseconds: (_scrubFraction! * _duration.inMilliseconds).round());

  /// 0..1 的进度条值。
  double get sliderValue {
    if (_scrubFraction != null) return _scrubFraction!;
    if (_duration <= Duration.zero) return 0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  bool get scrubbing => _scrubFraction != null;

  int? get previousEpisode {
    if (_episodes.isNotEmpty) {
      for (var i = _episodes.length - 1; i >= 0; i--) {
        final item = _episodes[i];
        if (item.epNum < _ep && !item.locked) return item.epNum;
      }
      return null;
    }
    return _ep > 1 ? _ep - 1 : null;
  }

  int? get nextEpisode {
    if (_episodes.isNotEmpty) {
      for (final item in _episodes) {
        if (item.epNum > _ep && !item.locked) return item.epNum;
      }
      return null;
    }
    return _ep + 1;
  }

  bool get canPrevious => previousEpisode != null;
  bool get canNext => nextEpisode != null;

  void _subscribe() {
    _positionSub = controller.positionStream.listen(_onPosition);
    _durationSub = controller.durationStream.listen((d) {
      if (_disposed || d == _duration) return;
      _duration = d;
      _notify();
    });
    _playingSub = controller.playingStream.listen((p) {
      if (_disposed || p == _playing) return;
      _playing = p;
      _notify();
    });
    _bufferingSub = controller.bufferingStream.listen((b) {
      if (_disposed || b == _buffering) return;
      _buffering = b;
      _notify();
    });
    _completedSub = controller.completedStream.listen((completed) {
      if (!_disposed && completed) _onCompleted();
    });
    _errorSub = controller.errorStream.listen((message) {
      if (_disposed || message.trim().isEmpty) return;
      _error = message;
      _loading = false;
      _notify();
    });
  }

  void _onPosition(Duration pos) {
    if (_disposed || _scrubFraction != null) return;
    if (pos != Duration.zero &&
        (pos - _position).abs() < const Duration(milliseconds: 200)) {
      return;
    }
    _position = pos;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _notifyMetadata() {
    if (_disposed) return;
    _metadata.notifyListeners();
    notifyListeners();
  }

  /// 进入页面时加载详情并播放初始集。
  Future<void> start() async {
    final load = _loadDetail();
    final play = playEpisode(_ep);
    await Future.wait<void>([load, play]);
  }

  /// 路由参数变化：重新加载剧集列表并播放对应集。
  Future<void> updateRoute(String id, int ep) async {
    if (_disposed) return;
    if (_id == id && _ep == ep) return;
    _id = id;
    _ep = ep;
    _detail = null;
    _episodes = const <EpisodeItem>[];
    _notifyMetadata();
    await start();
  }

  Future<void> _loadDetail() async {
    final repo = repository;
    if (repo == null || _disposed) return;
    _detailLoading = true;
    _notifyMetadata();
    try {
      final detail = await repo.detail(_id);
      if (_disposed || detail.id != _id) return;
      final sorted = [...?detail.episodes]
        ..sort((a, b) => a.epNum.compareTo(b.epNum));
      _detail = detail;
      _episodes = sorted;
    } catch (e) {
      debugPrint('[desktop player] detail load skipped: $e');
    } finally {
      _detailLoading = false;
      if (!_disposed) _notifyMetadata();
    }
  }

  /// 切换并播放指定集；不 push 新路由，返回时仍回到原详情页。
  Future<void> playEpisode(int ep) async {
    if (_disposed) return;
    final token = ++_playToken;
    _ep = ep;
    _position = Duration.zero;
    _duration = Duration.zero;
    _scrubFraction = null;
    _loading = true;
    _error = null;
    _notifyMetadata();

    try {
      if (!controller.available) {
        throw StateError('PlayerService 未注册，无法播放');
      }
      final repo = repository;
      if (repo == null) {
        throw StateError('HuangguoRepository 未注册，无法解析播放地址');
      }
      await controller.ensureInitialized();
      final info = await repo.playback(_id, ep);
      if (_disposed || token != _playToken) return;
      await controller.play(info.url);
      await controller.setSpeed(_speed);
      await controller.setVolume(_muted ? 0 : _volume);
    } catch (e) {
      if (_disposed || token != _playToken) return;
      _error = '$e';
      _notify();
    } finally {
      if (!_disposed && token == _playToken) {
        _loading = false;
        _notify();
      }
    }
  }

  void _onCompleted() {
    if (!_autoNext) {
      unawaited(controller.pause());
      return;
    }
    final next = nextEpisode;
    if (next != null) {
      unawaited(playEpisode(next));
    } else {
      unawaited(controller.pause());
    }
  }

  void togglePlay() {
    if (!controller.available) return;
    unawaited(controller.playOrPause());
  }

  void seek(Duration target) {
    if (!controller.available) return;
    _position = target;
    _notify();
    unawaited(controller.seek(target));
  }

  void seekBy(Duration delta) {
    final upper =
        _duration > Duration.zero ? _duration : const Duration(days: 1);
    final raw = _position + delta;
    final target = raw < Duration.zero
        ? Duration.zero
        : (raw > upper ? upper : raw);
    seek(target);
  }

  void beginScrub() {
    _scrubFraction = sliderValue;
    _notify();
  }

  void updateScrub(double value) {
    _scrubFraction = value.clamp(0.0, 1.0);
    _notify();
  }

  void endScrub() {
    final fraction = _scrubFraction;
    _scrubFraction = null;
    if (fraction != null && _duration > Duration.zero) {
      seek(Duration(milliseconds: (fraction * _duration.inMilliseconds).round()));
    } else {
      _notify();
    }
  }

  void setAutoNext(bool value) {
    if (_autoNext == value) return;
    _autoNext = value;
    _notify();
  }

  void togglePanel() {
    _panelOpen = !_panelOpen;
    _notifyMetadata();
  }

  void setSpeed(double value) {
    _speed = value;
    _notify();
    if (controller.available) unawaited(controller.setSpeed(value));
  }

  void setVolume(double value) {
    final v = value.clamp(0.0, 1.0);
    _volume = v;
    _muted = v == 0;
    _notify();
    if (controller.available) unawaited(controller.setVolume(_muted ? 0 : v));
  }

  void toggleMute() {
    _muted = !_muted;
    _notify();
    if (controller.available) {
      unawaited(controller.setVolume(_muted ? 0 : _volume));
    }
  }

  /// 键盘音量步进（↑/↓）：静音时按加号恢复原有音量，静音时按减号保持不变。
  void adjustVolume(double delta) {
    if (delta == 0) return;
    if (_muted) {
      if (delta <= 0) return;
      _muted = false;
      _notify();
      if (controller.available) unawaited(controller.setVolume(_volume));
      return;
    }
    setVolume((_volume + delta).clamp(0.0, 1.0));
  }

  /// 窗口失焦（切到其他应用/最小化）时暂停；仅在真正播放中生效，切回不自动续播。
  void pauseForFocusLoss() {
    if (!_playing || !controller.available) return;
    unawaited(controller.pause());
  }

  @override
  void dispose() {
    _disposed = true;
    _playToken++;
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _bufferingSub?.cancel();
    _completedSub?.cancel();
    _errorSub?.cancel();
    _metadata.dispose();
    // 播放器为 GetIt 单例，只暂停、不 dispose。
    unawaited(controller.pause());
    super.dispose();
  }
}

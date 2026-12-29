import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../di_access.dart' show runtimeConfigOrFallback;
import 'playback_url_resolver.dart';
import 'player_controller.dart';

/// 桌面播放会话：统一持有剧集列表、播放状态与控制操作。
///
/// 普通模式与全屏模式共享同一会话，避免重复订阅播放器流或重复切集；
/// 位置流做 200ms 节流并只通知局部控件，避免高频 setState 抖动。
/// 取链/解密/防盗链代理与失败恢复链路对齐移动端：
/// `PlaybackUrlResolver`（加密通道取链 + Worker 回退 + TTL/LRU 缓存 + 本地 HLS 代理）
/// + `PlaybackErrorWatchdog`（静默卡死判定）+ `RecoveryBackoff`（指数退避与熔断）。
class PlayerSession extends ChangeNotifier {
  PlayerSession({
    required this.controller,
    required this.repository,
    required String id,
    required int ep,
    String Function(String url)? urlResolver,
    PlaybackUrlResolver? playbackUrlResolver,
  })  : _id = id,
        _ep = ep,
        _urlResolver = playbackUrlResolver ??
            PlaybackUrlResolver(
              repository: repository,
              proxyMapper: urlResolver,
              onForceRefresh: PlaybackUrlResolver.invalidateEdgeSessions,
            ) {
    _subscribe();
  }

  final DesktopPlayerController controller;
  final HuangguoRepository? repository;

  /// 播放地址解析与缓存（对齐移动端 EpisodeUrlResolver + MediaPrefetchService）。
  final PlaybackUrlResolver _urlResolver;

  /// 仅在剧集/标题/当前集/面板开关等低频数据变化时通知。
  final ChangeNotifier _metadata = ChangeNotifier();
  Listenable get metadataListenable => _metadata;

  final RecoveryBackoff _backoff = RecoveryBackoff();
  final PlaybackErrorWatchdog _stallWatchdog = PlaybackErrorWatchdog();
  Timer? _recoveryTimer;
  PlaybackRecoveryPlan? _lastRecoveryPlan;
  String _lastStreamError = '';
  bool _videoReady = false;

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

  String get _lineKey => runtimeConfigOrFallback().baseUrl;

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
    _errorSub = controller.errorStream.listen(_onPlayerError);
  }

  void _onPosition(Duration pos) {
    if (_disposed) return;
    _stallWatchdog.onPositionAdvanced(pos);
    if (_scrubFraction != null) return;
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
  ///
  /// 锁定集与非法集号直接忽略，避免选集面板 / 快捷键绕过锁定限制。
  /// [forceRefresh] 为 true 时跳过地址缓存并重置加密会话、重测线路（换源恢复）。
  Future<void> playEpisode(int ep, {bool forceRefresh = false}) async {
    if (_disposed || ep < 1) return;
    for (final item in _episodes) {
      if (item.epNum == ep && item.locked) return;
    }
    final token = ++_playToken;
    _recoveryTimer?.cancel();
    _stallWatchdog.reset();
    _lastStreamError = '';
    _videoReady = false;
    _ep = ep;
    _position = Duration.zero;
    _duration = Duration.zero;
    _scrubFraction = null;
    _loading = true;
    _buffering = false;
    _playing = false;
    _error = null;
    _notifyMetadata();

    try {
      if (!controller.available) {
        throw StateError('PlayerService 未注册，无法播放');
      }
      await controller.ensureInitialized();
      final playUrl = await _urlResolver.resolve(
        _id,
        ep,
        forceRefresh: forceRefresh,
      );
      if (_disposed || token != _playToken) return;
      await controller.play(playUrl);
      await controller.setSpeed(_speed);
      await controller.setVolume(_muted ? 0 : _volume);
      if (_disposed || token != _playToken) return;
      _videoReady = true;
      _lastRecoveryPlan = null;
      _backoff.recordSuccess(_lineKey);
    } catch (e) {
      _handleFailure(e, token);
    } finally {
      if (!_disposed && token == _playToken) {
        _loading = false;
        _notify();
      }
    }
  }

  /// 播放中错误不来自 `open()` 的 Future，需通过 stream.error 捕获；
  /// 与移动端一致，仅在错误后位置长时间无推进时判定为静默卡死并触发恢复。
  void _onPlayerError(String message) {
    if (_disposed || _loading || _error != null || !_videoReady) return;
    final text = message.trim();
    if (text.isEmpty) return;
    _lastStreamError = text;
    debugPrint('[desktop player] stream.error: $text');
    _stallWatchdog.onError(
      _position,
      _onPlaybackStalled,
    );
  }

  void _onPlaybackStalled(String reason) {
    final token = _playToken;
    if (_disposed || _loading || _error != null || !_videoReady) return;
    final message = _lastStreamError;
    if (message.isEmpty) return;
    debugPrint('[desktop player] stalled playback: $reason');
    final plan = classifyPlaybackError(message);
    _lastRecoveryPlan = plan;
    // 与移动端一致：流错误静默卡死仅对「可同源重试」类错误走退避重试，
    // 鉴权/资源/解码等分层错误直接暴露错误层交给用户处理。
    if (plan.primary != RecoveryAction.retrySameSource) {
      _handleFailure(message, token);
      return;
    }
    final delay = _backoff.nextDelay(_lineKey);
    if (delay == null) {
      _handleFailure(message, token);
      return;
    }
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, () {
      if (_disposed || token != _playToken || _error != null) return;
      unawaited(playEpisode(_ep));
    });
  }

  /// 统一按分层恢复计划处理起播/取链/播放失败，并按退避策略自动同源重试。
  void _handleFailure(Object e, int token) {
    if (_disposed || token != _playToken) return;
    final plan = classifyPlaybackError(e);
    _lastRecoveryPlan = plan;
    _error = '$e';
    _videoReady = false;
    _notify();
    _scheduleAutoRetry(token);
  }

  void _scheduleAutoRetry(int token) {
    final plan = _lastRecoveryPlan;
    if (plan == null ||
        !plan.automatic ||
        plan.primary != RecoveryAction.retrySameSource) {
      return;
    }
    final delay = _backoff.nextDelay(_lineKey);
    if (delay == null) return;
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, () {
      if (_disposed || token != _playToken || _error == null) return;
      unawaited(playEpisode(_ep));
    });
  }

  /// 用户手动重试：重置退避与熔断并强制重新取链。
  Future<void> retry() async {
    _backoff.reset();
    _lastRecoveryPlan = null;
    await playEpisode(_ep, forceRefresh: true);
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

  void playPrevious() {
    final previous = previousEpisode;
    if (previous != null) unawaited(playEpisode(previous));
  }

  void playNext() {
    final next = nextEpisode;
    if (next != null) unawaited(playEpisode(next));
  }

  void togglePanel() {
    _panelOpen = !_panelOpen;
    _notifyMetadata();
  }

  void openPanel() {
    if (_panelOpen) return;
    _panelOpen = true;
    _notifyMetadata();
  }

  void closePanel() {
    if (!_panelOpen) return;
    _panelOpen = false;
    _notifyMetadata();
  }

  /// 快捷键调节音量（步进 0~1）。
  void adjustVolume(double delta) {
    setVolume(((_muted ? 0.0 : _volume) + delta).clamp(0.0, 1.0));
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
    _recoveryTimer?.cancel();
    _stallWatchdog.reset();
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

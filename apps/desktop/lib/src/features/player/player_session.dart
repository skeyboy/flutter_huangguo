import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import 'playback_coordinator.dart';
import 'playback_url_resolver.dart';
import 'player_controller.dart';

/// 桌面播放会话：UI 状态聚合层。
///
/// 播放业务（详情、取链、进度、续播、预取、错误恢复、首帧/旧帧）由
/// [PlaybackCoordinator] 承担；本类仅维护控制层显隐、清屏、防误触锁定、
/// 临时倍速、拖动预览等交互状态，并保留全部既有公开 API 与签名。
class PlayerSession extends ChangeNotifier {
  PlayerSession({
    required this.controller,
    required this.repository,
    required String id,
    required int ep,
    String Function(String url)? urlResolver,
    PlaybackUrlResolver? playbackUrlResolver,
    CacheService? cache,
    PlaybackCoordinator? coordinator,
    HgHlsProxy? hlsProxy,
    DateTime Function()? now,
    Duration autoNextCountdown = const Duration(seconds: 3),
    Future<List<QualityVariant>> Function(String rawUrl)? qualityVariantLoader,
  })  : _urlResolver = playbackUrlResolver ??
            PlaybackUrlResolver(
              repository: repository,
              proxyMapper: urlResolver,
              onForceRefresh: PlaybackUrlResolver.invalidateEdgeSessions,
            ) {
    _autoNextController = AutoNextController(countdown: autoNextCountdown)
      ..addListener(_notify);
    _coordinator = coordinator ??
        PlaybackCoordinator(
          controller: controller,
          repository: repository,
          urlResolver: _urlResolver,
          id: id,
          ep: ep,
          cache: cache,
          hlsProxy: hlsProxy,
          now: now,
          qualityVariantLoader: qualityVariantLoader,
        );
    _coordinator.onAutoNextPaused = showControls;
    _coordinator.onEpisodeCompleted = _handleEpisodeCompleted;
    _coordinator.addListener(_onPlaybackChanged);
    _coordinator.metadata.addListener(_metadata.notifyListeners);
  }

  final DesktopPlayerController controller;
  final HuangguoRepository? repository;

  /// 播放地址解析与缓存（对齐移动端 EpisodeUrlResolver + MediaPrefetchService）。
  final PlaybackUrlResolver _urlResolver;

  /// 业务协调层；注入时用外部实例，默认从构造参数组装并安全解析 CacheService。
  late final PlaybackCoordinator _coordinator;

  PlaybackUrlResolver get urlResolver => _urlResolver;
  PlaybackCoordinator get coordinator => _coordinator;

  /// 仅在剧集/标题/当前集/面板开关等低频数据变化时通知。
  final ChangeNotifier _metadata = ChangeNotifier();
  Listenable get metadataListenable => _metadata;

  // ---- 交互状态 ----
  bool _panelOpen = false;
  double _speed = 1.0;
  double _volume = 1.0;
  bool _muted = false;
  double? _scrubFraction;
  bool _cleanScreen = false;
  bool _locked = false;
  bool _controlsVisible = true;
  bool _tempBoost = false;
  bool _endGuidanceVisible = false;
  bool _endGuidanceHasNext = false;
  late final AutoNextController _autoNextController;
  Timer? _controlsHideTimer;
  ({bool idle})? _lastControlSnapshot;
  bool _disposed = false;

  // ---- 既有公开 getter ----
  String get id => _coordinator.id;
  int get ep => _coordinator.ep;
  VideoDetail? get detail => _coordinator.detail;
  List<EpisodeItem> get episodes => _coordinator.episodes;
  bool get detailLoading => _coordinator.detailLoading;
  bool get loading => _coordinator.loading;
  bool get buffering => _coordinator.buffering;
  bool get playing => _coordinator.playing;
  bool get autoNext => _coordinator.autoNext;
  bool get panelOpen => _panelOpen;
  double get speed => _speed;
  double get volume => _volume;
  bool get muted => _muted;
  Duration get position => _coordinator.position;
  Duration get duration => _coordinator.duration;
  String? get error => _coordinator.error;

  /// 拖动进度条时的预览时间。
  Duration get displayPosition => _scrubFraction == null
      ? _coordinator.position
      : Duration(
          milliseconds: (_scrubFraction! * _coordinator.duration.inMilliseconds)
              .round(),
        );

  /// 0..1 的进度条值。
  double get sliderValue {
    if (_scrubFraction != null) return _scrubFraction!;
    final dur = _coordinator.duration;
    if (dur <= Duration.zero) return 0;
    return (_coordinator.position.inMilliseconds / dur.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  bool get scrubbing => _scrubFraction != null;

  int? get previousEpisode => _coordinator.previousEpisode;
  int? get nextEpisode => _coordinator.nextEpisode;
  bool get canPrevious => _coordinator.canPrevious;
  bool get canNext => _coordinator.canNext;

  // ---- 红果交互新增公开 getter ----

  /// 清屏模式：隐藏控制层与浮层，Esc / C 恢复。
  bool get cleanScreen => _cleanScreen;

  /// 防误触锁定：屏蔽快捷键与滚轮切集，Esc 解锁由页面层处理。
  bool get locked => _locked;

  /// 控制层显隐；播放中 3s 后自动隐藏，清屏态强制隐藏。
  bool get controlsVisible => !_cleanScreen && _controlsVisible;

  /// 长按右键临时 2× 倍速。
  bool get tempBoost => _tempBoost;

  /// 实际生效倍速。
  double get effectiveSpeed => _tempBoost ? 2.0 : _speed;

  /// 真实首帧已出。
  bool get firstFrameReady => _coordinator.firstFrameReady;

  /// 同剧切集保留旧帧（10s 兜底取消）。
  bool get holdPreviousFrame => _coordinator.holdPreviousFrame;

  /// 距片尾 <=5s 且自动连播开启且存在下一可播集。
  bool get nextEpisodeHint {
    final dur = _coordinator.duration;
    return dur > Duration.zero &&
        dur - _coordinator.position <= const Duration(seconds: 5) &&
        autoNext &&
        canNext;
  }

  /// 已看集号集合。
  Set<int> get watchedEpisodes => _coordinator.watchedEpisodes;

  /// 当前错误是否可走「重试 / 切换线路」恢复。
  bool get errorActionable => _coordinator.errorActionable;

  /// 片尾 3s 自动连播倒计时是否进行中。
  bool get autoNextActive => _autoNextController.active;

  /// 倒计时剩余秒数（3 → 2 → 1）。
  int get autoNextRemaining => _autoNextController.remaining;

  /// 片尾引导（取消连播 / 自动连播关闭 / 末集）是否展示。
  bool get endGuidanceVisible => _endGuidanceVisible;

  /// 片尾引导是否存在可播下一集。
  bool get endGuidanceHasNext => _endGuidanceHasNext;

  // ---- 通知与状态同步 ----

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _notifyMetadata() {
    if (_disposed) return;
    _metadata.notifyListeners();
    notifyListeners();
  }

  void _onPlaybackChanged() {
    _notify();
    _syncControlsAutoHide();
  }

  void _syncAudio() {
    _coordinator.updateAudio(
      speed: effectiveSpeed,
      volume: _muted ? 0 : _volume,
    );
  }

  /// 仅当影响自动隐藏的状态真正变化时重排定时器，避免 200ms 位置刷新不断续期。
  ({bool idle}) get _controlSnapshot => (
        idle: !_canAutoHideControls(),
      );

  bool _canAutoHideControls() =>
      _coordinator.playing &&
      !_coordinator.loading &&
      _coordinator.error == null &&
      !_coordinator.buffering &&
      !scrubbing &&
      !_locked &&
      !_cleanScreen &&
      !_panelOpen &&
      !_tempBoost;

  void _syncControlsAutoHide() {
    final snapshot = _controlSnapshot;
    if (snapshot == _lastControlSnapshot) return;
    _lastControlSnapshot = snapshot;
    if (!_canAutoHideControls()) {
      _controlsHideTimer?.cancel();
      _controlsHideTimer = null;
      if (!_cleanScreen && !_controlsVisible) {
        _controlsVisible = true;
        _notify();
      }
    } else if (_controlsVisible) {
      scheduleControlsHide();
    }
  }

  // ---- 既有公开方法 ----

  Future<void> start() => _coordinator.start();

  Future<void> updateRoute(String id, int ep) => _coordinator.updateRoute(id, ep);

  Future<void> playEpisode(int ep, {bool forceRefresh = false}) {
    _cancelEndGuidance();
    return _coordinator.playEpisode(ep, forceRefresh: forceRefresh);
  }

  Future<void> retry() => _coordinator.retry();

  /// 真实 HLS 清晰度档位与选择态（单流时为空，不伪造档位）。
  List<QualityVariant> get qualityVariants => _coordinator.qualityVariants;
  String get qualityKey => _coordinator.qualityKey;
  bool get canSwitchQuality => _coordinator.canSwitchQuality;
  String? get selectedQualityLabel => _coordinator.selectedQualityLabel;
  Future<void> setQuality(String key) => _coordinator.setQuality(key);

  /// 片尾分层交互：自动连播开且有下一集时启动 3s 倒计时；否则停留片尾引导。
  void _handleEpisodeCompleted({
    required bool autoNext,
    required int? nextEpisode,
  }) {
    if (_disposed) return;
    // 片尾交互属于用户决策点，退出清屏/锁屏以免倒计时或引导不可见。
    if (_cleanScreen) setCleanScreen(false);
    if (_locked) setLocked(false);
    _endGuidanceVisible = false;
    if (decideCompletionOutcome(
          autoPlayNext: autoNext,
          hasNext: nextEpisode != null,
        ) ==
        CompletionOutcome.autoNext) {
      _autoNextController.start(() {
        if (!_disposed && nextEpisode != null) {
          unawaited(playEpisode(nextEpisode));
        }
      });
      return;
    }
    _endGuidanceHasNext = nextEpisode != null;
    _endGuidanceVisible = true;
    unawaited(controller.pause());
    _notify();
  }

  void _cancelEndGuidance() {
    _autoNextController.cancel();
    if (_endGuidanceVisible) {
      _endGuidanceVisible = false;
      _notify();
    }
  }

  /// 取消本轮倒计时（不修改自动连播偏好），转入片尾引导。
  void cancelAutoNext() {
    if (!_autoNextController.active) return;
    _autoNextController.cancel();
    _endGuidanceHasNext = nextEpisode != null;
    _endGuidanceVisible = true;
    _notify();
  }

  /// 倒计时条「立即播放」：取消计时并立刻切下一集。
  void playNextNow() {
    final next = nextEpisode;
    if (next == null) {
      cancelAutoNext();
      return;
    }
    unawaited(playEpisode(next));
  }

  /// 片尾引导的「下一集」按钮。
  void endGuidanceNext() => playNextNow();

  /// 片尾引导的「重播」按钮：从本集 0s 重新播放。
  Future<void> replayCurrentEpisode() async {
    _cancelEndGuidance();
    if (!controller.available) return;
    await controller.seek(Duration.zero);
    if (!_coordinator.playing) await controller.playOrPause();
  }

  void playPrevious() {
    if (_locked) return;
    final previous = previousEpisode;
    if (previous != null) unawaited(playEpisode(previous));
  }

  void playNext() {
    if (_locked) return;
    final next = nextEpisode;
    if (next != null) unawaited(playEpisode(next));
  }

  void togglePlay() {
    if (_locked || !controller.available) return;
    unawaited(controller.playOrPause());
  }

  void seek(Duration target) {
    if (_locked) return;
    _coordinator.seek(target);
  }

  void seekBy(Duration delta) {
    if (_locked) return;
    final upper =
        _coordinator.duration > Duration.zero
            ? _coordinator.duration
            : const Duration(days: 1);
    final raw = _coordinator.position + delta;
    final target = raw < Duration.zero
        ? Duration.zero
        : (raw > upper ? upper : raw);
    seek(target);
  }

  void beginScrub() {
    if (_locked) return;
    _scrubFraction = sliderValue;
    _coordinator.setScrubbing(true);
    _notify();
    _syncControlsAutoHide();
  }

  void updateScrub(double value) {
    if (_locked) return;
    _scrubFraction = value.clamp(0.0, 1.0);
    _notify();
  }

  void endScrub() {
    final fraction = _scrubFraction;
    _scrubFraction = null;
    _coordinator.setScrubbing(false);
    if (fraction != null && _coordinator.duration > Duration.zero) {
      seek(Duration(
        milliseconds: (fraction * _coordinator.duration.inMilliseconds).round(),
      ));
    } else {
      _notify();
      _syncControlsAutoHide();
    }
  }

  void setAutoNext(bool value) {
    if (!value && _autoNextController.active) cancelAutoNext();
    _coordinator.setAutoNext(value);
  }

  void togglePanel() {
    if (_locked) return;
    _panelOpen = !_panelOpen;
    _notifyMetadata();
    _syncControlsAutoHide();
  }

  void openPanel() {
    if (_locked || _panelOpen) return;
    _panelOpen = true;
    _notifyMetadata();
    _syncControlsAutoHide();
  }

  void closePanel() {
    if (!_panelOpen) return;
    _panelOpen = false;
    _notifyMetadata();
    _syncControlsAutoHide();
  }

  void setSpeed(double value) {
    if (_locked) return;
    _speed = value;
    _notify();
    _syncAudio();
  }

  void setVolume(double value) {
    if (_locked) return;
    final v = value.clamp(0.0, 1.0);
    _volume = v;
    _muted = v == 0;
    _notify();
    _syncAudio();
  }

  void toggleMute() {
    if (_locked) return;
    _muted = !_muted;
    _notify();
    _syncAudio();
  }

  /// 键盘音量步进（↑/↓）：静音时按加号恢复原有音量，静音时按减号保持不变。
  void adjustVolume(double delta) {
    if (_locked || delta == 0) return;
    if (_muted) {
      if (delta <= 0) return;
      _muted = false;
      _notify();
      _syncAudio();
      return;
    }
    setVolume((_volume + delta).clamp(0.0, 1.0));
  }

  /// 窗口失焦（切到其他应用/最小化）时暂停；仅在真正播放中生效，切回不自动续播。
  void pauseForFocusLoss() => _coordinator.pauseForFocusLoss();

  // ---- 红果交互新增公开方法 ----

  void setCleanScreen(bool value) {
    if (_cleanScreen == value) return;
    _cleanScreen = value;
    if (value) {
      closePanel();
    } else {
      _controlsVisible = true;
      showControls();
    }
    _notify();
    _syncControlsAutoHide();
  }

  void toggleCleanScreen() => setCleanScreen(!_cleanScreen);

  void setLocked(bool value) {
    if (_locked == value) return;
    _locked = value;
    _notify();
    _syncControlsAutoHide();
  }

  void toggleLocked() => setLocked(!_locked);

  void showControls() {
    _controlsVisible = true;
    _notify();
    scheduleControlsHide();
  }

  void hideControls() {
    _controlsVisible = false;
    _notify();
  }

  void scheduleControlsHide() {
    _controlsHideTimer?.cancel();
    _controlsHideTimer = null;
    if (!_canAutoHideControls()) return;
    _controlsHideTimer = Timer(const Duration(seconds: 3), () {
      if (_disposed || !_canAutoHideControls()) return;
      _controlsVisible = false;
      _notify();
    });
  }

  void setBoost(bool value) {
    if (_tempBoost == value) return;
    _tempBoost = value;
    _notify();
    _syncAudio();
    _syncControlsAutoHide();
  }

  void onFirstFrame() => _coordinator.onFirstFrame();

  void persistProgressNow() {
    unawaited(_coordinator.persistProgressNow());
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _controlsHideTimer?.cancel();
    _autoNextController.dispose();
    _coordinator.removeListener(_onPlaybackChanged);
    _coordinator.metadata.removeListener(_metadata.notifyListeners);
    _coordinator.dispose();
    _metadata.dispose();
    super.dispose();
  }
}

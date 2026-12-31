import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../di_access.dart' show runtimeConfigOrFallback, tryGet;
import 'playback_url_resolver.dart';
import 'player_controller.dart';

/// 自动重试来源：看门狗自愈时必须只取消「静默卡死」触发的定时器，
/// 不影响起播失败后的退避自动重试。
enum _RecoveryTimerKind { failure, stall }

/// 桌面播放器纯业务协调层（无 UI 依赖，可构造注入全部外部依赖做单元测试）。
///
/// 负责：详情加载与剧集排序、取链与代理、按集进度持久化（2s 节流 + 近尾重置 +
/// 单调合并）、首次进入续播、自动连播、下一集地址/媒体预取、分层错误恢复、
/// 首帧与同剧切集旧帧保持。
class PlaybackCoordinator extends ChangeNotifier {
  PlaybackCoordinator({
    required this.controller,
    required this.urlResolver,
    required String id,
    required int ep,
    this.repository,
    CacheService? cache,
    HgHlsProxy? hlsProxy,
    LocalLibraryRepository? libraryRepository,
    RecoveryBackoff? backoff,
    PlaybackErrorWatchdog? stallWatchdog,
    String Function()? lineKeyResolver,
    DateTime Function()? now,
    Duration? prefetchDelay,
    Duration? holdPreviousFrameTimeout,
    Future<List<QualityVariant>> Function(String rawUrl)? qualityVariantLoader,
  })  : _id = id,
        _ep = ep,
        _cache = cache ?? tryGet<CacheService>(),
        _hlsProxy = hlsProxy,
        _libraryRepository = libraryRepository,
        _backoff = backoff ?? RecoveryBackoff(),
        _stallWatchdog = stallWatchdog ?? PlaybackErrorWatchdog(),
        _lineKeyResolver =
            lineKeyResolver ?? (() => runtimeConfigOrFallback().baseUrl),
        _now = now ?? DateTime.now,
        // 起播后错峰预取下一集地址，避免与首集取链/首帧竞争，
        // 同时不污染同期依赖精确取链次数的调用方。
        _prefetchDelay = prefetchDelay ?? const Duration(milliseconds: 1500),
        _holdFrameTimeout =
            holdPreviousFrameTimeout ?? const Duration(seconds: 10),
        _qualityVariantLoader = qualityVariantLoader {
    _subscribe();
  }

  final DesktopPlayerController controller;
  final HuangguoRepository? repository;
  final PlaybackUrlResolver urlResolver;

  /// 低频元数据通知（剧集、详情、当前集、详情加载态）。
  final ChangeNotifier metadata = ChangeNotifier();

  final CacheService? _cache;
  final HgHlsProxy? _hlsProxy;
  final LocalLibraryRepository? _libraryRepository;
  final RecoveryBackoff _backoff;
  final PlaybackErrorWatchdog _stallWatchdog;
  final String Function() _lineKeyResolver;
  final DateTime Function() _now;
  final Duration _prefetchDelay;
  final Duration _holdFrameTimeout;
  final Future<List<QualityVariant>> Function(String rawUrl)?
      _qualityVariantLoader;

  /// 自动连播关闭或末集结束时回调，供 UI 层立即显示控制条。
  void Function()? onAutoNextPaused;

  /// 本集播放完成回调：由会话层决定「倒计时自动连播 / 片尾引导」，
  /// 使桌面端与移动端共享同一套红果式片尾交互。
  void Function({required bool autoNext, required int? nextEpisode})?
      onEpisodeCompleted;

  Timer? _recoveryTimer;
  _RecoveryTimerKind? _recoveryTimerKind;
  PlaybackRecoveryPlan? _lastRecoveryPlan;
  String _lastStreamError = '';
  bool _videoReady = false;

  Timer? _prefetchTimer;
  Timer? _holdFrameTimer;
  int? _tailPrefetchToken;

  /// 最后一次进度落盘时间（2s 节流）。
  int _lastProgressSaveMs = 0;

  /// 本页会话中已首次进入过的集号：首次进入允许按历史进度续播，
  /// 页内再次主动切到该集时尊重用户选择，从 0 起播。
  final Set<int> _enteredEpisodes = <int>{};
  final Set<int> _watchedEpisodes = <int>{};

  /// 起播续播位置，供 duration 就绪后做近尾兜底校正。
  Duration? _startAtForCurrent;

  bool _scrubbing = false;
  double _playSpeed = 1.0;
  double _playVolume = 1.0;
  bool _disposed = false;
  int _playToken = 0;
  int _qualityLoadToken = 0;
  List<QualityVariant> _qualityVariants = const <QualityVariant>[];
  String _qualityKey = kAutoQualityKey;
  String _masterPlayUrl = '';

  String _id;
  int _ep;
  VideoDetail? _detail;
  List<EpisodeItem> _episodes = const <EpisodeItem>[];
  bool _detailLoading = false;
  bool _loading = false;
  bool _buffering = false;
  bool _playing = false;
  bool _autoNext = true;
  bool _firstFrameReady = false;
  bool _holdPreviousFrame = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;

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
  bool get firstFrameReady => _firstFrameReady;
  bool get holdPreviousFrame => _holdPreviousFrame;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get error => _error;

  /// 当前错误是否存在「重试 / 切换线路」可执行恢复动作。
  bool get errorActionable =>
      _error != null && classifyPlaybackError(_error!).actionable;
  Set<int> get watchedEpisodes => Set<int>.unmodifiable(_watchedEpisodes);

  /// 当前剧集从真实 HLS 主清单解析出的清晰度档位；单流时为空。
  List<QualityVariant> get qualityVariants => _qualityVariants;
  String get qualityKey => _qualityKey;
  bool get canSwitchQuality => _qualityVariants.length > 1;
  /// 当前手动选择的档位标签；自动档位或单流时为 null。
  String? get selectedQualityLabel {
    if (_qualityKey == kAutoQualityKey) return null;
    for (final item in _qualityVariants) {
      if (item.key == _qualityKey) return item.label;
    }
    return null;
  }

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

  String get _lineKey => _lineKeyResolver();

  // ---------------------------------------------------------------------------
  // 订阅播放器流
  // ---------------------------------------------------------------------------

  void _subscribe() {
    _positionSub = controller.positionStream.listen(_onPosition);
    _durationSub = controller.durationStream.listen(_onDuration);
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

  void _onDuration(Duration d) {
    if (_disposed || d == _duration) return;
    _duration = d;
    final resume = _startAtForCurrent;
    if (resume != null &&
        d > const Duration(seconds: 3) &&
        d - resume <= const Duration(seconds: 3)) {
      _startAtForCurrent = null;
      unawaited(controller.seek(Duration.zero));
      unawaited(persistProgress(Duration.zero, fromSeek: true));
    }
    _notify();
  }

  void _onPosition(Duration pos) {
    if (_disposed) return;
    final wasArmed = _stallWatchdog.armed;
    _stallWatchdog.onPositionAdvanced(pos);
    // 看门狗自愈（位置重新推进）时取消此前已排队的静默卡死恢复定时器。
    if (wasArmed && !_stallWatchdog.armed) _cancelStallRecovery();
    if (_scrubbing) return;
    if (pos != Duration.zero &&
        (pos - _position).abs() < const Duration(milliseconds: 200)) {
      return;
    }
    _position = pos;
    _maybePersistThrottled(pos);
    _maybeTailPrefetch(pos);
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _notifyMetadata() {
    if (_disposed) return;
    metadata.notifyListeners();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 入口：详情、路由、起播
  // ---------------------------------------------------------------------------

  Future<void> start() async {
    await Future.wait<void>([loadDetail(), playEpisode(_ep)]);
  }

  Future<void> updateRoute(String id, int ep) async {
    if (_disposed) return;
    if (_id == id && _ep == ep) return;
    await persistProgressNow();
    _id = id;
    _ep = ep;
    _enteredEpisodes.clear();
    _watchedEpisodes.clear();
    _detail = null;
    _episodes = const <EpisodeItem>[];
    _detailLoading = false;
    _notifyMetadata();
    await start();
  }

  Future<void> loadDetail() async {
    final repo = repository;
    if (repo == null || _disposed) return;
    final id = _id;
    _detailLoading = true;
    _notifyMetadata();
    try {
      final detail = await repo.detail(id);
      if (_disposed || detail.id != id) return;
      final sorted = [...?detail.episodes]
        ..sort((a, b) => a.epNum.compareTo(b.epNum));
      _detail = detail;
      _episodes = sorted;
      _refreshWatchedEpisodes();
    } catch (e) {
      debugPrint('[desktop player] detail load skipped: $e');
    } finally {
      _detailLoading = false;
      if (!_disposed) _notifyMetadata();
    }
  }

  void _refreshWatchedEpisodes() {
    final cache = _cache;
    if (cache == null) return;
    final candidates = <int>{..._episodes.map((e) => e.epNum), _ep};
    for (final ep in candidates) {
      if (ep < 1) continue;
      final p = cache.detailedProgressOf(_id, ep);
      if (p != null && !p.placeholder && p.position > const Duration(seconds: 1)) {
        if (_watchedEpisodes.add(ep)) _notifyMetadata();
      }
    }
  }

  /// 切换并播放指定集；锁定集与非法集号直接忽略。
  ///
  /// [forceRefresh] 跳过地址缓存并重置加密会话、重测线路；
  /// [allowResume] 为 false 时（自动重试/手动重试）不再读取历史进度，也不消耗首次进入标记。
  Future<void> playEpisode(
    int ep, {
    bool forceRefresh = false,
    bool allowResume = true,
    bool holdFrame = true,
  }) async {
    if (_disposed || ep < 1) return;
    for (final item in _episodes) {
      if (item.epNum == ep && item.locked) return;
    }
    // 切集前立即落盘上一集，避免用户快速连续切集丢进度。
    if (ep != _ep && _videoReady) unawaited(persistProgressNow());

    final sameDramaSwitch = ep != _ep && _videoReady;
    final token = ++_playToken;
    _cancelRecovery();
    _stallWatchdog.reset();
    _lastStreamError = '';
    _videoReady = false;
    _prefetchTimer?.cancel();
    _tailPrefetchToken = null;
    _firstFrameReady = false;
    _holdFrameTimer?.cancel();
    if (sameDramaSwitch && holdFrame) {
      _holdPreviousFrame = true;
      _holdFrameTimer = Timer(_holdFrameTimeout, () {
        if (_disposed || token != _playToken) return;
        _holdPreviousFrame = false;
        _notify();
      });
    } else {
      _holdPreviousFrame = false;
    }

    final firstEntry = allowResume
        ? _enteredEpisodes.add(ep)
        : _enteredEpisodes.contains(ep);
    final startAt = allowResume && firstEntry ? _resolveStartAt(ep) : Duration.zero;
    _startAtForCurrent =
        startAt > Duration.zero ? startAt : null;

    _ep = ep;
    _position = startAt;
    _duration = Duration.zero;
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
      final resolved = await urlResolver.resolveWithRaw(
        _id,
        ep,
        forceRefresh: forceRefresh,
      );
      if (_disposed || token != _playToken) return;
      // 切集重置清晰度档位，异步解析真实多流，不阻塞起播。
      _masterPlayUrl = resolved.raw;
      _qualityKey = kAutoQualityKey;
      _qualityVariants = const <QualityVariant>[];
      final qualityToken = ++_qualityLoadToken;
      unawaited(_loadQualityVariants(resolved.raw, qualityToken));
      await controller.play(
        resolved.playable,
        startAt: startAt > Duration.zero ? startAt : null,
      );
      await controller.setSpeed(_playSpeed);
      await controller.setVolume(_playVolume);
      if (_disposed || token != _playToken) return;
      _videoReady = true;
      _lastRecoveryPlan = null;
      _backoff.recordSuccess(_lineKey);
      // 起播写 0 占位，绝不冲掉同集已有真实进度。
      final cache = _cache;
      if (cache != null) {
        unawaited(
          cache.saveEpisodeProgress(
            _id,
            ep,
            startAt.inMilliseconds,
            placeholder: startAt == Duration.zero,
          ),
        );
      }
      if (startAt > const Duration(seconds: 1) &&
          _watchedEpisodes.add(ep)) {
        _notifyMetadata();
      }
      _scheduleNextUrlPrefetch(token);
    } catch (e) {
      _handleFailure(e, token);
    } finally {
      if (!_disposed && token == _playToken) {
        _loading = false;
        _notify();
      }
    }
  }

  /// 异步读取当前剧集的真实 HLS 变体；仅当主清单确实有多档位时开放切换。
  Future<void> _loadQualityVariants(String rawUrl, int token) async {
    final loader = _qualityVariantLoader;
    final proxy = loader == null ? _hlsProxy ?? tryGet<HgHlsProxy>() : null;
    final List<QualityVariant> variants;
    try {
      variants = loader != null
          ? await loader(rawUrl)
          : proxy != null
              ? await proxy.manifestVariants(rawUrl)
              : const <QualityVariant>[];
    } catch (_) {
      return;
    }
    if (_disposed || token != _qualityLoadToken || _masterPlayUrl != rawUrl) {
      return;
    }
    _qualityVariants = variants.length > 1
        ? List<QualityVariant>.unmodifiable(variants)
        : const <QualityVariant>[];
    _notify();
  }

  /// 切换真实清晰度档位：保留当前进度、倍速与音量，仅重开对应变体清单。
  Future<void> setQuality(String key) async {
    if (_disposed || !canSwitchQuality || key == _qualityKey) return;
    if (key != kAutoQualityKey &&
        !_qualityVariants.any((item) => item.key == key)) {
      return;
    }
    final url = resolveQualityPlayUrl(
      masterUrl: _masterPlayUrl,
      variants: _qualityVariants,
      selectedKey: key,
      toPlayableUrl: urlResolver.mapToPlayable,
    );
    final pos = _position;
    _qualityKey = key;
    _cancelStallRecovery();
    _stallWatchdog.reset();
    _notify();
    try {
      await controller.play(url, startAt: pos > Duration.zero ? pos : null);
      await controller.setSpeed(_playSpeed);
      await controller.setVolume(_playVolume);
    } catch (e) {
      debugPrint('[desktop player] quality switch failed: $e');
    }
  }

  /// 首次进入当前集时的续播位置；近尾（<=3s）直接重置为 0。
  Duration _resolveStartAt(int ep) {
    final cache = _cache;
    if (cache == null) return Duration.zero;
    final saved = cache.detailedProgressOf(_id, ep);
    if (saved == null || saved.placeholder || saved.reset) return Duration.zero;
    if (saved.position <= const Duration(seconds: 1)) return Duration.zero;
    final dur = _episodeDuration(ep);
    if (dur > Duration.zero &&
        saved.position >= dur - const Duration(seconds: 3)) {
      unawaited(cache.saveEpisodeProgress(_id, ep, 0, reset: true));
      return Duration.zero;
    }
    return saved.position;
  }

  Duration _episodeDuration(int ep) {
    for (final item in _episodes) {
      if (item.epNum == ep && (item.durationSec ?? 0) > 0) {
        return Duration(seconds: item.durationSec!);
      }
    }
    return Duration.zero;
  }

  void _scheduleNextUrlPrefetch(int token) {
    _prefetchTimer?.cancel();
    _prefetchTimer = Timer(_prefetchDelay, () {
      if (_disposed || token != _playToken) return;
      unawaited(prefetchNextEpisode(token: token));
    });
  }

  void _maybeTailPrefetch(Duration pos) {
    final dur = _duration;
    if (dur <= Duration.zero || dur - pos > const Duration(seconds: 5)) return;
    final token = _playToken;
    if (_tailPrefetchToken == token) return;
    _tailPrefetchToken = token;
    unawaited(prefetchNextEpisode(includeMedia: true, token: token));
  }

  /// 预取下一集地址；[includeMedia] 为 true 时额外调用 `HgHlsProxy.prefetch`
  /// 缓存清单/key/前几个分片。全部失败静默，支持 `shouldContinue` 中止。
  Future<void> prefetchNextEpisode({
    bool includeMedia = false,
    int? token,
  }) async {
    final activeToken = token ?? _playToken;
    final next = nextEpisode;
    if (next == null) return;
    final id = _id;
    final ep = _ep;
    bool alive() =>
        !_disposed && activeToken == _playToken && _id == id && _ep == ep;
    if (!alive()) return;
    try {
      await urlResolver.prefetch(id, next, shouldContinue: alive);
    } catch (_) {}
    if (!includeMedia || !alive()) return;
    final proxy = _hlsProxy ?? tryGet<HgHlsProxy>();
    if (proxy == null) return;
    try {
      final raw = await urlResolver.resolveRaw(id, next);
      if (!alive()) return;
      await proxy.prefetch(raw, shouldContinue: alive);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 进度持久化：2s 节流、近尾重置、单调合并
  // ---------------------------------------------------------------------------

  void setScrubbing(bool value) => _scrubbing = value;

  void updateAudio({double? speed, double? volume}) {
    if (speed != null) _playSpeed = speed;
    if (volume != null) _playVolume = volume;
    if (controller.available) {
      if (speed != null) unawaited(controller.setSpeed(speed));
      if (volume != null) unawaited(controller.setVolume(volume));
    }
  }

  void setAutoNext(bool value) {
    if (_autoNext == value) return;
    _autoNext = value;
    _notify();
  }

  void seek(Duration target) {
    if (_disposed || !controller.available) return;
    _position = target;
    _notify();
    unawaited(controller.seek(target));
    unawaited(persistProgress(target, fromSeek: true));
    _maybeTailPrefetch(target);
  }

  void _maybePersistThrottled(Duration pos) {
    if (!_playing || _loading || _error != null) return;
    if (_now().millisecondsSinceEpoch - _lastProgressSaveMs < 2000) return;
    _lastProgressSaveMs = _now().millisecondsSinceEpoch;
    unawaited(persistProgress(pos));
  }

  Future<void> persistProgressNow() async {
    _lastProgressSaveMs = _now().millisecondsSinceEpoch;
    await persistProgress(_position);
  }

  /// 落盘单集进度。
  ///
  /// - 距片尾 <=3s 视为从头重看，写 `reset: true` 的 0；
  /// - 用户主动 seek 按 [shouldResetProgress] 判定是否覆盖单调高水位；
  /// - 普通推进由 [CacheService.saveEpisodeProgress] 做单调合并。
  Future<void> persistProgress(
    Duration pos, {
    bool fromSeek = false,
  }) async {
    final cache = _cache;
    if (cache == null || _disposed || _id.isEmpty || _ep < 1) return;
    final dur = _duration;
    final nearEnd =
        dur > Duration.zero && (dur - pos) <= const Duration(seconds: 3);
    final target =
        nearEnd ? Duration.zero : (pos < Duration.zero ? Duration.zero : pos);
    var reset = nearEnd;
    final saved = cache.detailedProgressOf(_id, _ep);
    if (!reset && fromSeek && saved != null) {
      reset = shouldResetProgress(
        previous: saved.position,
        next: target,
        duration: dur,
      );
    }
    if (!reset &&
        saved != null &&
        !saved.placeholder &&
        saved.position >= target) {
      return;
    }
    try {
      await cache.saveEpisodeProgress(
        _id,
        _ep,
        target.inMilliseconds,
        reset: reset,
      );
      if (reset || target > const Duration(seconds: 1)) {
        if (_watchedEpisodes.add(_ep)) _notifyMetadata();
      }
    } catch (e) {
      debugPrint('[desktop player] persist progress skipped: $e');
    }
  }

  Future<void> _markFinished() async {
    _watchedEpisodes.add(_ep);
    await persistProgress(
      _duration > Duration.zero ? _duration : _position,
      fromSeek: true,
    );
    final repo = _libraryRepository ?? tryGet<LocalLibraryRepository>();
    if (repo != null) {
      try {
        await repo.recordHistory(
          videoId: _id,
          ep: _ep,
          positionMs: 0,
          finished: true,
        );
      } catch (e) {
        debugPrint('[desktop player] record finished history skipped: $e');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 首帧 / 旧帧保持
  // ---------------------------------------------------------------------------

  void onFirstFrame() {
    if (_disposed) return;
    _holdFrameTimer?.cancel();
    var changed = false;
    if (!_firstFrameReady) {
      _firstFrameReady = true;
      changed = true;
    }
    if (_holdPreviousFrame) {
      _holdPreviousFrame = false;
      changed = true;
    }
    if (changed) _notify();
  }

  // ---------------------------------------------------------------------------
  // 分层错误恢复
  // ---------------------------------------------------------------------------

  void _onPlayerError(String message) {
    if (_disposed || _loading || _error != null || !_videoReady) return;
    final text = message.trim();
    if (text.isEmpty) return;
    _lastStreamError = text;
    debugPrint('[desktop player] stream.error: $text');
    _cancelStallRecovery();
    _stallWatchdog.onError(_position, _onPlaybackStalled);
  }

  void _onPlaybackStalled(String reason) {
    final token = _playToken;
    if (_disposed || _loading || _error != null || !_videoReady) return;
    final message = _lastStreamError;
    if (message.isEmpty) return;
    debugPrint('[desktop player] stalled playback: $reason');
    final plan = classifyPlaybackError(message);
    _lastRecoveryPlan = plan;
    // 与移动端一致：仅「可同源重试」走退避重试，其余直接暴露错误层。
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
    _recoveryTimerKind = _RecoveryTimerKind.stall;
    _recoveryTimer = Timer(delay, () {
      _recoveryTimerKind = null;
      if (_disposed || token != _playToken || _error != null) return;
      unawaited(playEpisode(_ep, allowResume: false, holdFrame: false));
    });
  }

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
    _recoveryTimerKind = _RecoveryTimerKind.failure;
    _recoveryTimer = Timer(delay, () {
      _recoveryTimerKind = null;
      if (_disposed || token != _playToken || _error == null) return;
      unawaited(playEpisode(_ep, allowResume: false, holdFrame: false));
    });
  }

  void _cancelStallRecovery() {
    if (_recoveryTimerKind != _RecoveryTimerKind.stall) return;
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _recoveryTimerKind = null;
  }

  void _cancelRecovery() {
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _recoveryTimerKind = null;
  }

  Future<void> retry() async {
    _backoff.reset();
    _lastRecoveryPlan = null;
    await playEpisode(_ep, forceRefresh: true, allowResume: false);
  }

  void _onCompleted() {
    unawaited(_markFinished());
    final handler = onEpisodeCompleted;
    if (handler != null) {
      handler(autoNext: _autoNext, nextEpisode: nextEpisode);
      return;
    }
    final next = nextEpisode;
    if (_autoNext && next != null) {
      unawaited(playEpisode(next));
    } else {
      unawaited(controller.pause());
      onAutoNextPaused?.call();
    }
  }

  void pauseForFocusLoss() {
    if (!_playing || !controller.available) return;
    unawaited(controller.pause());
  }

  @override
  void dispose() {
    if (_disposed) return;
    // 退出立即落盘（同步读取当前 _id/_ep/_position）。
    unawaited(persistProgressNow());
    _disposed = true;
    _playToken++;
    _cancelRecovery();
    _prefetchTimer?.cancel();
    _holdFrameTimer?.cancel();
    _stallWatchdog.reset();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _bufferingSub?.cancel();
    _completedSub?.cancel();
    _errorSub?.cancel();
    metadata.dispose();
    // 播放器为 GetIt 单例，只暂停、不 dispose。
    unawaited(controller.pause());
    super.dispose();
  }
}

import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../router/app_router.dart';
import '../../services/episode_url_resolver.dart';
import '../../services/media_prefetch_service.dart';
import '../../services/pip_service.dart';
import '../../services/playback_metrics.dart';
import '../../utils/system_ui.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';
import 'early_recommendation.dart';
import 'episode_drawer.dart';
import 'episode_switch.dart';
import 'player_resume.dart';
import 'player_widgets.dart';
import 'short_drama_page_physics.dart';

/// 最后一集播完后获取「推荐下一部」；网络失败静默返回 null，不阻塞片尾重播。
Future<VideoCard?> fetchRecommendedNextVideo(
  HuangguoRepository repository,
  String videoId,
) async {
  try {
    return await repository.nextVideo(videoId);
  } catch (_) {
    return null;
  }
}

@RoutePage()
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    @PathParam('id') required this.id,
    @PathParam('ep') required this.ep,
  });

  final String id;
  final int ep;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

/// 横屏画面上下滑调节的目标
enum _AdjustMode { none, brightness, volume }

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  static const Duration _autoHideDelay = Duration(seconds: 3);

  /// 长按倍速的固定倍率
  static const double _boostSpeed = 2.0;

  final PlayerService _player = GetIt.I<PlayerService>();
  final FeedPrefetcher _feed = GetIt.I<FeedPrefetcher>();
  final MediaPrefetchService _mediaPrefetch = GetIt.I<MediaPrefetchService>();
  final CacheService _cache = GetIt.I<CacheService>();
  final HgRuntimeConfig _config = GetIt.I<HgRuntimeConfig>();
  final TokenStore _store = GetIt.I<TokenStore>();
  final EndpointResolver _endpoints = GetIt.I<EndpointResolver>();
  final EdgeClient _edge = GetIt.I<EdgeClient>();
  final EpisodeUrlResolver _urlResolver = EpisodeUrlResolver.instance;
  final PlaybackMetricsCollector _metrics = PlaybackMetricsCollector.instance;
  final RecoveryBackoff _backoff = RecoveryBackoff();

  /// 切集/切作品/退出时不再依赖全局 epoch：由 [_prefetchStillWanted] 判断
  /// 目标是否仍在当前集 ~ 后续 2 集窗口内。
  final Set<String> _nearEndPrefetch = <String>{};

  late int _ep;
  VideoDetail? _detail;
  List<int> _episodeNumbers = const [];

  /// 当前集接口返回的原始播放地址（未过本地代理），作为 VideoPoster 的稳定缓存 key。
  String? _originPlayUrl;
  PageController? _pageController;

  /// 当前持有视频纹理的选集下标；与 [_ep] 分离，滑动结束时才迁移纹理，
  /// 避免手势中途旧集闪回封面。
  int _textureIndex = 0;

  /// 持有视频纹理的选集是否已确认真实首帧。
  bool _textureFrameReady = false;
  bool _videoReady = false;
  bool _firstFrameReady = false;
  bool _loading = true;
  bool _buffering = false;
  String? _error;

  /// 当前错误是否值得对同一播放地址重试（403/404/410/401 等明确拒绝为 false）。
  bool _errorRetryable = true;
  PlaybackRecoveryPlan? _lastRecoveryPlan;
  bool _completionHandled = false;

  /// 片尾「即将播放下一集」3 秒倒计时（取消仅对本次生效，不改全局偏好）
  final AutoNextController _autoNext = AutoNextController();

  /// 无下一集时异步拉取的「推荐下一部」作品；仅在完结态展示。
  VideoCard? _recommendedNext;
  bool _recommendationLoading = false;
  int _recommendationToken = 0;

  /// 距离播放完成 [TokenStore.endRecommendLeadSeconds] 时提前展示的推荐小窗。
  bool _earlyHintVisible = false;
  bool _earlyHintTriggered = false;
  VideoCard? _earlyRecommendedNext;
  bool _earlyRecommendationLoading = false;
  int _earlyRecommendationToken = 0;

  /// 切集上下文与同剧交接旧帧（10s 超时兜底恢复封面）
  EpisodeSwitchContext _switchContext = EpisodeSwitchContext.coldStart;
  bool _holdPreviousFrame = false;
  Timer? _holdFrameTimer;

  /// 起播/切集耗时计时上下文与分桶（urlCacheHit/urlCacheMiss/sameSeries/crossSeries）
  DateTime? _timingStartedAt;
  String _timingBucket = 'cold';

  /// 自动恢复退避计时器与播放/缓冲时长采样
  Timer? _recoveryTimer;
  DateTime? _bufferingSince;
  DateTime? _playingSince;

  /// 当前错误周期内已调度的自动重试次数（>1 时展示「重连中」轻提示）
  int _autoRetryCount = 0;

  /// 当前集上次落盘的进度位置，用于识别用户显式回拖（允许覆盖单调取大）
  int _lastPersistedPosMs = 0;

  /// 横屏状态（false = 竖屏刷短剧布局，true = 横屏剧集播放布局）
  bool _landscape = false;
  bool _orientationInitialized = false;

  /// 待应用的续播位置（同一集有本地进度时，起播时即 seek 到该位置）
  Duration? _pendingResume;

  /// 本次播放已就绪（续播处理完成），此后才允许写入进度，避免覆盖旧进度
  bool _resumeResolved = false;

  /// 续播目标与落地时间：open/seek 期间忽略播放器短暂回传的 0 位置，
  /// 防止把刚恢复的历史进度写回 0。
  Duration? _resumeTarget;
  DateTime? _resumeAppliedAt;

  DateTime _lastPersistAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 键盘快捷键焦点（方向键切换横竖屏）
  final FocusNode _keyFocus = FocusNode(debugLabel: 'player');

  /// 画面控件跨选集 item 迁移时复用同一 State（保留纹理/首帧状态，避免闪封面）
  final GlobalKey _videoKey = GlobalKey(debugLabel: 'player-video');

  /// 常驻右侧互动栏的 Element 句柄：竖屏双击点赞时触发其点赞按钮，
  /// 复用互动栏自身的乐观更新/计数/本地与远端同步，避免双份点赞状态。
  final GlobalKey _interactionBarKey = GlobalKey(
    debugLabel: 'player-interaction-bar',
  );

  bool _showControls = true;
  bool _draggingSlider = false;
  bool _playing = false;
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  /// 锁屏：屏蔽所有手势与控制栏，仅保留单击唤出「点击解锁」
  bool _locked = false;
  bool _unlockHint = false;
  Timer? _unlockHintTimer;

  /// 长按 2× 倍速进行中
  bool _boostActive = false;

  /// 亮度（1 = 原始亮度，通过黑色遮罩降暗，不改系统设置）与音量（0~1）
  double _brightness = 1.0;
  double _volume = 1.0;
  _AdjustMode _adjustMode = _AdjustMode.none;
  Timer? _adjustHideTimer;

  /// 双击快进/快退反馈（横屏）与双击点赞反馈（竖屏）
  Offset? _lastTapPos;
  bool? _seekFlashLeft;
  int _seekFlashSeconds = 10;
  int _seekFlashNonce = 0;
  Timer? _seekFlashTimer;

  /// 竖屏双击点赞红心动效序号与落点
  int _heartNonce = 0;
  Offset? _heartPos;

  /// 横屏整屏横向拖动 seek（横滑超过阈值才激活，防误触）
  bool _seekDragArmed = false;
  bool _seekDragActive = false;
  double _seekDragStartMs = 0;
  double _seekDragDelta = 0;

  Timer? _hideTimer;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<String>? _errorSub;
  StreamSubscription<bool>? _pipModeSub;
  StreamSubscription<void>? _appStoppedSub;
  int _loadToken = 0;

  /// 播放中 `Player.stream.error` 看门狗：libmpv 分片抖动常自行恢复，
  /// 仅在连续错误且位置无推进时进入既有退避/熔断恢复链。
  final PlaybackErrorWatchdog _stallWatchdog = PlaybackErrorWatchdog();
  String _lastStreamError = '';

  /// 当前是否处于桌面悬浮窗（画中画）播放态
  bool _pipActive = false;

  bool get _gesturesEnabled =>
      !_pipActive && _error == null && !_loading && _firstFrameReady;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _autoNext.addListener(_onAutoNextChanged);
    _ep = widget.ep;
    _player.init();
    _metrics.startPeriodicLogging();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _enterImmersiveMode();
    _completedSub = _player.completedStream.listen(_onCompleted);
    _playingSub = _player.playingStream.listen(_onPlayingChanged);
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _durationSub = _player.durationStream.listen(_onDurationChanged);
    _bufferingSub = _player.bufferingStream.listen(_onBufferingChanged);
    _errorSub = _player.errorStream.listen(_onPlayerError);
    PipService.instance.ensureInitialized();
    _pipModeSub = PipService.instance.modeStream.listen(_onPipModeChanged);
    _appStoppedSub = PipService.instance.appStoppedStream.listen((_) {
      _onAppStopped();
    });
    unawaited(_syncPipState());
    _load(allowEpisodeRedirect: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    // 只在首次进入或方向真正变化时应用一次「展示控制层 + 启动自动隐藏计时」，
    // 避免旋转/依赖变化（如主题、媒体查询刷新）后控制层行为不一致。
    if (_orientationInitialized && _landscape == landscape) return;
    _orientationInitialized = true;
    _cancelAutoHide();
    setState(() {
      _landscape = landscape;
      // 横屏进入不再默认隐藏：先展示一次控制层（播放中由 _bumpControls 在
      // 3 秒后自动收起），避免旋转后面对无任何控件的全屏画面不知如何操作。
      _showControls = true;
      _locked = false;
      _unlockHint = false;
    });
    unawaited(_syncPlaybackSystemUi());
    _bumpControls();
  }

  @override
  void didUpdateWidget(covariant PlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      // 同一页面被复用到另一部剧：先保存旧剧进度，再清空旧详情并重新加载
      _cancelAutoNext();
      _clearRecommendation();
      _persistProgress(force: true, videoId: oldWidget.id);
      _loadToken++;
      _nearEndPrefetch.clear();
      _detail = null;
      _episodeNumbers = const [];
      _pageController?.dispose();
      _pageController = null;
      _ep = widget.ep;
      _textureIndex = 0;
      _textureFrameReady = false;
      _error = null;
      _errorRetryable = true;
      _loading = true;
      _pendingResume = null;
      _resumeResolved = false;
      _firstFrameReady = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      _showControls = true;
      _locked = false;
      _boostActive = false;
      _seekFlashLeft = null;
      // 跨作品切换不保留旧帧，也不沿用上一作品的恢复退避状态
      _switchContext = EpisodeSwitchContext.coldStart;
      _holdPreviousFrame = false;
      _holdFrameTimer?.cancel();
      _holdFrameTimer = null;
      _recoveryTimer?.cancel();
      _recoveryTimer = null;
      _lastPersistedPosMs = 0;
      _autoRetryCount = 0;
      _backoff.reset();
      _load(allowEpisodeRedirect: true);
    } else if (oldWidget.ep != widget.ep && widget.ep != _ep) {
      _switchEpisode(widget.ep);
    }
  }

  // ---------------------------------------------------------------------------
  // 数据加载与播放
  // ---------------------------------------------------------------------------

  Future<({String? url, Object? error, StackTrace? stack})> _tryPlayback(
    String id,
    int ep, {
    bool forceRefresh = false,
  }) async {
    try {
      final url =
          await _urlResolver.resolve(id, ep, forceRefresh: forceRefresh);
      return (url: url, error: null, stack: null);
    } catch (e, st) {
      return (url: null, error: e, stack: st);
    }
  }

  /// 结束长按倍速并恢复页面所选倍速
  void _cancelBoost() {
    if (!_boostActive) return;
    _boostActive = false;
    unawaited(_player.setSpeed(_speed));
  }

  Future<void> _load({
    bool forceDetail = false,
    bool allowEpisodeRedirect = false,
    bool switched = false,
    bool forceRefreshUrls = false,
  }) async {
    final token = ++_loadToken;
    _recoveryTimer?.cancel();
    _stallWatchdog.reset();
    _lastStreamError = '';
    final timingStartedAt = switched
        ? (_switchContext.startedAt ?? DateTime.now())
        : DateTime.now();
    _timingStartedAt = timingStartedAt;
    _timingBucket = switched
        ? _switchContext.kind.name
        : (_urlResolver.peek(widget.id, _ep) != null
            ? 'urlCacheHit'
            : 'urlCacheMiss');
    _cancelAutoHide();
    _cancelSeekFlash();
    _cancelBoost();
    _pendingResume = null;
    _resumeResolved = false;
    _resumeTarget = null;
    _resumeAppliedAt = null;
    _videoReady = false;
    _firstFrameReady = false;
    _textureFrameReady = false;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _errorRetryable = true;
      _buffering = false;
      _showControls = true;
      _seekFlashLeft = null;
    });
    unawaited(_syncPlaybackSystemUi());
    try {
      // 详情与播放地址互不依赖，并行获取：冷启动进入播放页少等一次 RTT；
      // 若详情/本地进度纠正了当前集数，再按修正后的集数重新取地址。
      var wantedEp = _ep;
      var playbackTask = _tryPlayback(
        widget.id,
        wantedEp,
        forceRefresh: forceRefreshUrls,
      );
      var detail = _detail;
      var detailJustLoaded = false;
      if (detail == null || forceDetail) {
        detail = await _feed.detailFor(widget.id);
        if (!mounted || token != _loadToken) return;
        _detail = detail;
        detailJustLoaded = true;
        final uid = detail.authorId;
        if (uid != null && uid > 0 && (detail.authorAvatar ?? '').isEmpty) {
          unawaited(_loadAuthorAvatar(uid, token));
        }
        _rebuildEpisodeNumbers();
        if (_episodeNumbers.isNotEmpty && !_episodeNumbers.contains(_ep)) {
          _ep = _episodeNumbers.first;
        }
      }
      // 解析持久化进度：首次进入纠正到上次观看集数，避免从路由默认集开始
      // 并把旧进度覆盖；页内切集尊重用户选择，仅在切回同集时续播。
      final resume = resolvePlaybackResume(
        requestedEp: _ep,
        saved: _cache.progressOf(widget.id),
        playableEpisodes: _episodeNumbers,
        allowEpisodeRedirect: allowEpisodeRedirect,
        episodeProgressOf: (ep) => _cache.episodeProgressOf(widget.id, ep),
      );
      if (resume.ep != _ep) {
        _ep = resume.ep;
        _textureIndex = _pageIndexFor(_ep);
        _textureFrameReady = false;
        final controller = _pageController;
        if (controller != null) {
          controller.dispose();
          _pageController = PageController(initialPage: _textureIndex);
        }
      }
      // 详情就绪后再创建 PageController，用 initialPage 无动画定位到当前集
      _pageController ??= PageController(initialPage: _pageIndexFor(_ep));
      _pendingResume = resume.startAt;
      if (detailJustLoaded) {
        // 首次进入该集即写入本地观看历史，带上续播位置避免抹掉已有进度
        _recordLocalHistory(
          widget.id,
          _ep,
          resume.startAt?.inMilliseconds ?? 0,
        );
        if (mounted) setState(() {});
      }
      if (_ep != wantedEp) {
        wantedEp = _ep;
        playbackTask = _tryPlayback(
          widget.id,
          wantedEp,
          forceRefresh: forceRefreshUrls,
        );
      }
      // 预取后续 1~2 集（同作品选集列表）；媒体缓存仅 Wi-Fi 下写入
      _prefetchUpcomingEpisodes();
      final playback = await playbackTask;
      if (!mounted || token != _loadToken) return;
      if (playback.error != null) {
        Error.throwWithStackTrace(playback.error!, playback.stack!);
      }
      final infoUrl = playback.url!;
      if (infoUrl.isEmpty) {
        throw StateError('Playback url is empty');
      }
      setState(() {
        _loading = false;
        _error = null;
        _originPlayUrl = infoUrl;
        _position = _pendingResume ?? Duration.zero;
        _duration = Duration.zero;
      });
      // 解析出原始地址即预热 poster，与页面 VideoPoster 使用同一缓存 key。
      unawaited(
        VideoPosterCache.instance.getByKey(
          VideoPosterCache.keyFor(
            infoUrl,
            mediaId: widget.id,
            episode: _ep,
          ),
          videoUrl: infoUrl,
        ),
      );
      await _startPlay(infoUrl, token, startAt: _pendingResume);
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      _cancelAutoHide();
      _handlePlaybackFailure(e);
      setState(() {
        _loading = false;
        _error = e.toString();
        _showControls = true;
      });
      unawaited(_syncPlaybackSystemUi());
      _scheduleAutoRetry(token);
    }
  }

  /// 统一将播放失败映射为分层恢复计划，落地是否可重试与指标。
  void _handlePlaybackFailure(Object e) {
    final plan = classifyPlaybackError(e);
    _lastRecoveryPlan = plan;
    _errorRetryable = plan.primary == RecoveryAction.retrySameSource;
    _holdPreviousFrame = false;
    _holdFrameTimer?.cancel();
    _holdFrameTimer = null;
    _metrics.recordRecovery(plan.primary.name, plan.category);
  }

  /// 传输层瞬时失败按指数退避自动同源重试；熔断或达到上限时交给用户手动处理。
  void _scheduleAutoRetry(int token) {
    final plan = _lastRecoveryPlan;
    if (plan == null ||
        !plan.automatic ||
        plan.primary != RecoveryAction.retrySameSource) {
      return;
    }
    final delay = _backoff.nextDelay(_lineKey);
    if (delay == null) return;
    _autoRetryCount++;
    _metrics.recordAutoRetry();
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, () {
      if (!mounted || token != _loadToken || _error == null) return;
      unawaited(_load());
    });
  }

  String get _lineKey => _config.baseUrl;

  /// libmpv 播放中错误不来自 `open()` 的 Future，需通过 stream.error 捕获。
  void _onPlayerError(String message) {
    if (!mounted || _loading || _error != null || !_videoReady) return;
    _lastStreamError = message;
    debugPrint('[HG Player] stream.error: $message');
    _stallWatchdog.onError(
      _player.position,
      (reason) => _onPlaybackStalled(reason),
    );
  }

  /// 错误后位置长时间无推进：交给既有分层恢复/退避/熔断链路自动重试。
  void _onPlaybackStalled(String reason) {
    final token = _loadToken;
    if (!mounted || _loading || _error != null || !_videoReady) return;
    final message = _lastStreamError;
    if (message.isEmpty) return;
    debugPrint('[HG Player] stalled playback: $reason');
    final plan = classifyPlaybackError(message);
    _lastRecoveryPlan = plan;
    _metrics.recordRecovery('streamError', plan.category);
    final delay = _backoff.nextDelay(_lineKey);
    if (delay == null) {
      // 熔断中：暴露错误态，由用户选择重试/切换线路/下一集
      _handlePlaybackFailure(message);
      setState(() {
        _loading = false;
        _error = message;
        _showControls = true;
      });
      unawaited(_syncPlaybackSystemUi());
      return;
    }
    _autoRetryCount++;
    _metrics.recordAutoRetry();
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, () {
      if (!mounted || token != _loadToken || _error == null) return;
      unawaited(_load());
    });
  }

  Future<void> _startPlay(
    String url,
    int token, {
    Duration? startAt,
  }) async {
    if (!mounted || token != _loadToken) return;
    try {
      await _player.init();
      if (!mounted || token != _loadToken) return;
      // Wi-Fi 下经本地 HLS 缓存代理取流（命中预取分片），失败/非 Wi-Fi 回退直连
      final playUrl = await _mediaPrefetch.playbackUrl(url);
      if (!mounted || token != _loadToken) return;
      // 起播即带历史进度，避免从 0 播一段再跳到续播点
      await _player.play(playUrl, startAt: startAt);
      if (!mounted || token != _loadToken) return;
      _completionHandled = false;
      if (mounted) {
        setState(() {
          _videoReady = true;
          if (startAt != null) _position = startAt;
        });
      }
      // 换源后重新应用页面上选择的倍速
      await _player.setSpeed(_boostActive ? _boostSpeed : _speed);
      // 兜底确认续播位置已落地，并解锁进度写入
      await _applyPendingResume(token);
      unawaited(_syncPipState());
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      _cancelAutoHide();
      _handlePlaybackFailure(e);
      setState(() {
        _loading = false;
        _error = e.toString();
        _showControls = true;
      });
      unawaited(_syncPlaybackSystemUi());
      _scheduleAutoRetry(token);
    }
  }

  void _retry() {
    _autoRetryCount = 0;
    _metrics.recordRecovery('retryManual', _lastRecoveryPlan?.category ?? 'unknown');
    _load(forceDetail: _detail == null);
  }

  /// 切换线路重试：强制重测线路、清理旧鉴权会话并跳过地址缓存重新取链。
  Future<void> _retrySwitchLine() async {
    _autoRetryCount = 0;
    _metrics.recordRecovery('switchManual', _lastRecoveryPlan?.category ?? 'unknown');
    _backoff.reset();
    _urlResolver.invalidate(widget.id, _ep);
    _edge.clearSessions();
    try {
      await _endpoints.forceReprobe();
    } catch (_) {
      // 全部线路重测失败时仍尝试按现有 baseUrl 重新取链
    }
    if (!mounted) return;
    await _load(forceDetail: _detail == null, forceRefreshUrls: true);
  }

  /// 详情接口只返回 author.id/name，头像从 /api/users/{uid} 异步补齐。
  Future<void> _loadAuthorAvatar(int uid, int token) async {
    try {
      final profile = await _feed.authorFor('$uid');
      final avatar = profile.avatar?.trim() ?? '';
      if (!mounted || token != _loadToken || avatar.isEmpty) return;
      final detail = _detail;
      if (detail == null || detail.authorId != uid) return;
      setState(() => _detail = detail.copyWith(authorAvatar: avatar));
    } catch (_) {
      // 头像失败不影响作者主页入口
    }
  }

  /// 由详情构建可播放的集数列表（优先 episodes 的 epNum，其次 1..episodeCount）
  void _rebuildEpisodeNumbers() {
    final episodes = _detail?.episodes ?? const <EpisodeItem>[];
    if (episodes.isNotEmpty) {
      final playable = episodes
          .where((e) => !e.locked)
          .map((e) => e.epNum)
          .toList();
      if (playable.isNotEmpty) {
        _episodeNumbers = playable;
        return;
      }
    }
    final total = _detail?.episodeCount ?? 0;
    _episodeNumbers = total > 0
        ? List<int>.generate(total, (i) => i + 1)
        : const [];
    _textureIndex = _pageIndexFor(_ep);
    _textureFrameReady = _firstFrameReady;
  }

  int _pageIndexFor(int ep) {
    final index = _episodeNumbers.indexOf(ep);
    return index >= 0 ? index : 0;
  }

  /// PageView 上下滑动切集
  void _onPageChanged(int index) {
    if (index < 0 || index >= _episodeNumbers.length) return;
    final ep = _episodeNumbers[index];
    if (ep == _ep) return;
    _switchEpisode(ep, fromPageView: true);
  }

  /// 切到指定集并重新加载播放地址
  void _switchEpisode(int epNum, {bool fromPageView = false}) {
    if (epNum < 1) return;
    if (_episodeNumbers.isNotEmpty && !_episodeNumbers.contains(epNum)) return;
    if (epNum == _ep && _error == null) return;
    // 切集即停掉片尾连播倒计时，避免计时器泄漏或误切集
    _cancelAutoNext();
    _clearRecommendation();
    // 切换前保存当前集进度
    _persistProgress(force: true);
    _loadToken++;
    _recoveryTimer?.cancel();
    _cancelAutoHide();
    _cancelSeekFlash();
    _cancelBoost();
    _pendingResume = null;
    _resumeResolved = false;
    _lastPersistedPosMs = 0;
    _autoRetryCount = 0;
    // 同剧切集：保留上一集最后一帧交接新集，10s 内未出首帧才恢复封面兜底
    // 连续快速切集时上一轮交接可能仍在保持态，同样继续保留旧帧
    _switchContext =
        decideEpisodeSwitch(currentVideoId: widget.id, nextVideoId: widget.id);
    final holdFrame = shouldHoldPreviousFrame(
      keepPreviousFrame: _switchContext.keepPreviousFrame,
      videoReady: _videoReady,
      textureFrameReady: _textureFrameReady,
      alreadyHolding: _holdPreviousFrame,
      hasError: _error != null,
    );
    _videoReady = false;
    _firstFrameReady = false;
    _holdFrameTimer?.cancel();
    _holdFrameTimer = null;
    _holdPreviousFrame = holdFrame;
    if (holdFrame) {
      _holdFrameTimer = Timer(_switchContext.holdTimeout, () {
        if (!mounted || !_holdPreviousFrame) return;
        setState(() => _holdPreviousFrame = false);
      });
    }
    setState(() {
      _ep = epNum;
      _loading = true;
      _error = null;
      _errorRetryable = true;
      _buffering = false;
      _showControls = true;
      _position = Duration.zero;
      _duration = Duration.zero;
      _seekFlashLeft = null;
      _heartNonce = 0;
    });
    unawaited(_syncPlaybackSystemUi());
    unawaited(HapticFeedback.mediumImpact());
    // 非 PageView 手势触发的切集（自动连播 / 按钮 / 选集）同步滑动 PageView
    if (!fromPageView) {
      final controller = _pageController;
      if (controller != null && controller.hasClients) {
        controller.animateToPage(
          _pageIndexFor(epNum),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _load(switched: true);
  }

  int? _adjacentEpisode(int delta) {
    if (_episodeNumbers.isEmpty) return null;
    final index = _episodeNumbers.indexOf(_ep);
    if (index < 0) return null;
    final target = index + delta;
    if (target < 0 || target >= _episodeNumbers.length) return null;
    return _episodeNumbers[target];
  }

  /// 预取后续 1~2 集（同一作品的选集列表）：
  /// 详情互动计数/评论首页/作者/播放地址/封面始终预取；视频媒体仅 Wi-Fi 下
  /// 由 [MediaPrefetchService] 写入本地缓存。
  ///
  /// 取消条件用 [_prefetchStillWanted] 而非全局 epoch：切到下一集后，原本
  /// 预取的「下一集」仍在窗口内，不会被切集动作中断。
  void _prefetchUpcomingEpisodes({int basePriority = 1}) {
    final videoId = widget.id;
    final cover = _detail?.cover ?? '';
    for (final delta in const [1, 2]) {
      final ep = _adjacentEpisode(delta);
      if (ep == null) continue;
      final priority = basePriority + delta - 1;
      // 地址与媒体共用同一预取窗口判定：窗口外自动放弃，避免切集后旧任务空跑
      unawaited(
        _urlResolver.prefetch(
          videoId,
          ep,
          shouldContinue: () => _prefetchStillWanted(videoId, ep),
        ),
      );
      unawaited(
        _mediaPrefetch.prefetchVideo(
          videoId: videoId,
          ep: ep,
          coverUrl: cover,
          resolveCover: _config.resolveCover,
          priority: priority,
          shouldContinue: () => _prefetchStillWanted(videoId, ep),
        ),
      );
    }
  }

  /// 该集是否仍在预取窗口内（同一作品且为当前集或后续 1~2 集）。
  bool _prefetchStillWanted(String videoId, int ep) {
    if (!mounted || videoId != widget.id) return false;
    if (ep == _ep) return true;
    return ep == _adjacentEpisode(1) || ep == _adjacentEpisode(2);
  }

  /// 片尾前 5 秒触发一次后续 1~2 集的预加载。
  void _maybePrefetchNearEnd(Duration pos) {
    if (!mounted || _loading || _error != null || !_videoReady) return;
    final dur = _duration;
    if (dur <= Duration.zero || pos <= Duration.zero) return;
    final remaining = dur - pos;
    if (remaining > const Duration(seconds: 5) || remaining <= Duration.zero) {
      return;
    }
    final key = '${widget.id}:$_ep';
    if (!_nearEndPrefetch.add(key)) return;
    if (_nearEndPrefetch.length > 16) {
      _nearEndPrefetch.remove(_nearEndPrefetch.first);
    }
    _prefetchUpcomingEpisodes(basePriority: 0);
  }

  void _onCompleted(bool completed) {
    if (!completed || !mounted) return;
    if (!_videoReady || _loading || _error != null || _completionHandled) {
      return;
    }
    _completionHandled = true;
    // 立即把「已看完」落盘，避免切集/自动连播前进度回调覆盖状态
    _recordLocalHistory(
      widget.id,
      _ep,
      _duration.inMilliseconds,
      finished: true,
    );
    // 片尾保持控制层可见，供用户查看倒计时或点击下一集/重播
    _cancelAutoHide();
    if (!_locked) _setControlsVisible(true);
    final next = _adjacentEpisode(1);
    final outcome = decideCompletionOutcome(
      autoPlayNext: _store.autoPlayNext,
      hasNext: next != null,
    );
    if (outcome == CompletionOutcome.autoNext && next != null) {
      _startAutoNext(next);
    } else if (next == null) {
      _loadRecommendedNext();
    }
  }

  void _clearRecommendation() {
    _recommendationToken++;
    _recommendedNext = null;
    _recommendationLoading = false;
    _earlyRecommendationToken++;
    _earlyHintVisible = false;
    _earlyHintTriggered = false;
    _earlyRecommendedNext = null;
    _earlyRecommendationLoading = false;
  }

  /// 距离播放完成配置的提前量时展示推荐小窗，不阻塞当前播放。
  void _maybeShowEarlyRecommendation(Duration position) {
    final lead = _store.endRecommendLeadSeconds;
    if (shouldResetEarlyRecommendation(
      duration: _duration,
      position: position,
      leadSeconds: lead,
      visible: _earlyHintVisible,
    )) {
      _earlyHintVisible = false;
      _earlyHintTriggered = false;
      _earlyRecommendationToken++;
    }
    if (!shouldShowEarlyRecommendation(
      duration: _duration,
      position: position,
      leadSeconds: lead,
      enabled: _store.endRecommendHint,
      ready: _videoReady,
      loading: _loading,
      error: _error != null,
      completed: _completionHandled,
      pipActive: _pipActive,
      triggered: _earlyHintTriggered,
    )) {
      return;
    }
    _earlyHintTriggered = true;
    unawaited(_loadEarlyRecommendation());
  }

  /// 异步拉取提前推荐卡片；失败静默，不展示伪造内容。
  Future<void> _loadEarlyRecommendation() async {
    final token = ++_earlyRecommendationToken;
    if (mounted) {
      setState(() {
        _earlyHintVisible = true;
        _earlyRecommendationLoading = true;
      });
    }
    final card = await fetchRecommendedNextVideo(
      GetIt.I<HuangguoRepository>(),
      widget.id,
    );
    if (!mounted || token != _earlyRecommendationToken || _completionHandled) {
      return;
    }
    setState(() {
      _earlyRecommendedNext = card;
      _earlyRecommendationLoading = false;
    });
  }

  /// 最后一集播完后获取「推荐下一部」；若提前提示已拿到卡片则直接复用。
  Future<void> _loadRecommendedNext() async {
    final token = ++_recommendationToken;
    final early = _earlyRecommendedNext;
    _earlyHintVisible = false;
    if (early != null) {
      if (mounted) {
        setState(() {
          _recommendedNext = early;
          _recommendationLoading = false;
        });
      }
      return;
    }
    _recommendedNext = null;
    _recommendationLoading = true;
    if (mounted) setState(() {});
    final card = await fetchRecommendedNextVideo(
      GetIt.I<HuangguoRepository>(),
      widget.id,
    );
    if (!mounted || token != _recommendationToken || !_completionHandled) {
      return;
    }
    setState(() {
      _recommendedNext = card;
      _recommendationLoading = false;
    });
  }

  /// 红果式 3 秒「即将播放下一集」倒计时；到期自动切集。
  void _startAutoNext(int nextEp) {
    _cancelAutoNext();
    final completedEp = _ep;
    _autoNext.start(() {
      if (!mounted || !_completionHandled || _ep != completedEp) return;
      if (_adjacentEpisode(1) != nextEp) return;
      _switchEpisode(nextEp);
    });
  }

  /// 取消本次连播倒计时：不修改 [_store.autoPlayNext] 全局偏好。
  void _cancelAutoNext() {
    _autoNext.cancel();
  }

  void _onAutoNextChanged() {
    if (mounted) setState(() {});
  }

  /// 片尾引导仅在已播完、倒计时未激活且非加载/错误态时显示。
  bool get _endGuidanceVisible =>
      _completionHandled &&
      !_loading &&
      _error == null &&
      !_autoNext.active &&
      !_pipActive;

  /// 无下一集时从头重播当前集：复用既有 [_startPlay] 链路与当前播放地址。
  void _replayCurrentEpisode() {
    final url = _originPlayUrl;
    if (!mounted || url == null || url.isEmpty) return;
    _cancelAutoNext();
    _cancelAutoHide();
    _completionHandled = false;
    _lastPersistedPosMs = 0;
    _position = Duration.zero;
    unawaited(_cache.saveProgress(widget.id, _ep, 0, reset: true));
    _recordLocalHistory(widget.id, _ep, 0, finished: false);
    setState(() {});
    unawaited(
      _startPlay(url, _loadToken, startAt: Duration.zero).then((_) async {
        if (!mounted || _error != null) return;
        // 同源复用且 startAt 非正时 play() 不会主动 seek，显式归零保证从头重播
        await _player.seek(Duration.zero);
      }),
    );
  }

  Widget _buildAutoNextBanner(Translations t) {
    final pad = MediaQuery.paddingOf(context);
    return Positioned(
      key: const Key('player-auto-next-overlay'),
      left: 16,
      // 竖屏避让右侧常驻互动栏，避免倒计时期间遮挡点赞/选集按钮
      right: _landscape ? 16 : 72,
      bottom: pad.bottom + (_landscape ? 96 : 104),
      child: AutoNextCountdownBar(
        t: t,
        remaining: _autoNext.remaining,
        landscape: _landscape,
        onPlayNow: () {
          _cancelAutoNext();
          final next = _adjacentEpisode(1);
          if (next != null) _switchEpisode(next);
        },
        onCancel: () {
          _cancelAutoNext();
          _cancelAutoHide();
          if (!_locked) _setControlsVisible(true);
        },
      ),
    );
  }

  Widget _buildEndGuidance(Translations t) {
    final pad = MediaQuery.paddingOf(context);
    final next = _adjacentEpisode(1);
    final rec = _recommendedNext;

    Widget content;
    if (next != null) {
      EpisodeItem? epItem;
      for (final item in _detail?.episodes ?? const <EpisodeItem>[]) {
        if (item.epNum == next) {
          epItem = item;
          break;
        }
      }
      final epTitle = epItem?.title?.trim();
      content = PlayerEndNextCard(
        t: t,
        kind: PlayerEndNextKind.nextEpisode,
        title: (epTitle == null || epTitle.isEmpty)
            ? '${t.desktop.episodePrefix}$next${t.desktop.episodeSuffix}'
            : epTitle,
        subtitle: t.player.nextCountdown,
        onTap: () {
          final target = _adjacentEpisode(1);
          if (target != null) _switchEpisode(target);
        },
        onReplay: _replayCurrentEpisode,
      );
    } else if (rec != null || _recommendationLoading) {
      content = PlayerEndNextCard(
        t: t,
        kind: PlayerEndNextKind.recommendation,
        title: rec?.title ?? t.player.recommendNext,
        coverUrl: rec?.cover,
        loading: _recommendationLoading,
        onTap: rec == null
            ? null
            : () {
                if (!mounted) return;
                unawaited(context.router.replace(PlayerRoute(id: rec.id, ep: 1)));
              },
        onReplay: _replayCurrentEpisode,
      );
    } else {
      content = PlayerEndGuidanceBar(
        t: t,
        hasNext: false,
        onNext: () {},
        onReplay: _replayCurrentEpisode,
      );
    }

    return Positioned(
      key: const Key('player-end-guidance-overlay'),
      left: 16,
      right: _landscape ? 16 : 92,
      bottom: pad.bottom + (_landscape ? 96 : 104),
      child: content,
    );
  }

  /// 即将播完时的推荐小窗：可点击直接播放推荐作品，或关闭本次提示。
  Widget _buildEarlyRecommendationHint(Translations t) {
    final pad = MediaQuery.paddingOf(context);
    final rec = _earlyRecommendedNext;
    return Positioned(
      key: const Key('player-early-recommend-overlay'),
      left: 16,
      right: _landscape ? 16 : 92,
      bottom: pad.bottom + (_landscape ? 96 : 104),
      child: PlayerEndNextCard(
        t: t,
        kind: PlayerEndNextKind.recommendation,
        title: rec?.title ?? t.player.recommendNext,
        coverUrl: rec?.cover,
        loading: _earlyRecommendationLoading,
        onTap: rec == null
            ? null
            : () {
                if (!mounted) return;
                unawaited(context.router.replace(PlayerRoute(id: rec.id, ep: 1)));
              },
        onReplay: () {},
        onDismiss: () {
          _earlyRecommendationToken++;
          _earlyHintVisible = false;
          _earlyHintTriggered = true;
          _earlyRecommendationLoading = false;
          if (mounted) setState(() {});
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 播放状态与控制层显隐
  // ---------------------------------------------------------------------------

  void _onPlayingChanged(bool playing) {
    if (!mounted) return;
    final now = DateTime.now();
    if (playing) {
      _playingSince ??= now;
    } else {
      _flushPlayingDuration(now);
    }
    if (_playing != playing) {
      setState(() => _playing = playing);
    }
    if (playing) {
      if (_showControls && !_locked) _scheduleAutoHide();
    } else {
      _cancelAutoHide();
      _persistProgress(force: true);
      if (!_showControls && !_locked) {
        _setControlsVisible(true);
      }
    }
    unawaited(_syncPipState());
  }

  /// 累计播放时长，供缓冲占比指标分母使用。
  void _flushPlayingDuration([DateTime? now]) {
    final since = _playingSince;
    if (since == null) return;
    final elapsed = (now ?? DateTime.now()).difference(since);
    _playingSince = null;
    if (elapsed > Duration.zero) {
      _metrics.recordBuffering(Duration.zero, elapsed);
    }
  }

  void _onBufferingChanged(bool buffering) {
    if (!mounted || _buffering == buffering) return;
    final now = DateTime.now();
    if (buffering) {
      _bufferingSince = now;
    } else {
      final since = _bufferingSince;
      if (since != null) {
        _metrics.recordBuffering(now.difference(since), Duration.zero);
        _bufferingSince = null;
      }
    }
    setState(() => _buffering = buffering);
    if (buffering) {
      _cancelAutoHide();
    } else {
      _bumpControls();
    }
  }

  void _onPositionChanged(Duration position) {
    // 拖拽期间（进度条 / 整屏横滑）忽略播放器回传，避免进度被旧位置拉回。
    if (_draggingSlider) return;
    // 续播落地前播放器可能短暂回传 0 / 上一集位置，不能让它覆盖历史进度。
    final resumeTarget = _resumeTarget;
    final appliedAt = _resumeAppliedAt;
    if (resumeTarget != null &&
        appliedAt != null &&
        DateTime.now().difference(appliedAt) <
            const Duration(milliseconds: 800) &&
        position < resumeTarget - const Duration(seconds: 2)) {
      return;
    }
    _position = position;
    _stallWatchdog.onPositionAdvanced(position);
    // 片尾前 5 秒触发一次后续 1~2 集预加载（不受进度保存节流影响）
    _maybePrefetchNearEnd(position);
    _maybeShowEarlyRecommendation(position);
    _persistProgress();
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  // ---------------------------------------------------------------------------
  // 播放进度：记录与续播
  // ---------------------------------------------------------------------------

  /// 节流写入当前观看进度（同一作品只保留最近一集与位置）
  void _persistProgress({bool force = false, String? videoId, int? ep}) {
    if (!_resumeResolved) return;
    final pos = _position;
    if (pos <= Duration.zero) return;
    if (!force) {
      final now = DateTime.now();
      if (now.difference(_lastPersistAt) < const Duration(seconds: 2)) {
        return;
      }
      _lastPersistAt = now;
    }
    final id = videoId ?? widget.id;
    final currentEp = ep ?? _ep;
    // 用户显式回拖/重播导致进度大幅回退时允许覆盖单调取大（阈值见 shouldResetProgress）；
    // 小幅回看/正常推进仍走单调合并，避免误伤已看到的高水位。
    final reset = shouldResetProgress(
      previous: Duration(milliseconds: _lastPersistedPosMs),
      next: pos,
      duration: _duration,
    );
    if (id == widget.id && currentEp == _ep) {
      _lastPersistedPosMs = pos.inMilliseconds;
    }
    unawaited(
      _cache.saveProgress(
        id,
        currentEp,
        pos.inMilliseconds,
        reset: reset,
      ),
    );
    _recordLocalHistory(
      id,
      currentEp,
      pos.inMilliseconds,
      finished: _completionHandled ? true : false,
    );
  }

  /// 观看历史写入本地 SQLite（fire-and-forget，绝不阻塞播放）
  void _recordLocalHistory(
    String videoId,
    int ep,
    int positionMs, {
    bool? finished,
  }) {
    final detail = _detail;
    unawaited(() async {
      try {
        await GetIt.I<LocalLibraryRepository>().recordHistory(
          videoId: videoId,
          ep: ep < 1 ? 1 : ep,
          positionMs: positionMs,
          title: detail?.title,
          cover: detail?.cover,
          score: detail?.score,
          episodeCount: detail?.episodeCount,
          categoryName: detail?.cateId,
          authorId: detail?.authorId,
          authorName: detail?.authorName,
          authorAvatar: detail?.authorAvatar,
          tags: detail?.tags,
          finished: finished,
        );
      } catch (_) {}
    }());
  }

  /// 确认续播位置已落地：起播时已通过 startAt seek，这里只在位置仍明显
  /// 偏离目标时补一次 seek；无论成功或超时都解锁进度写入，避免永久不保存。
  Future<void> _applyPendingResume(int token) async {
    final target = _pendingResume;
    _pendingResume = null;
    if (target == null) {
      if (mounted && token == _loadToken) _resumeResolved = true;
      return;
    }
    try {
      Duration? duration;
      for (var i = 0; i < 30; i++) {
        final d = _player.duration;
        if (d > Duration.zero) {
          duration = d;
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!mounted || token != _loadToken) return;
      }
      if (!mounted || token != _loadToken) return;
      final nearEnd =
          duration != null && target >= duration - const Duration(seconds: 2);
      final desired = nearEnd ? Duration.zero : target;
      if ((desired - _player.position).abs() >
          const Duration(seconds: 2)) {
        await _player.seek(desired).timeout(const Duration(seconds: 2));
      }
      if (!mounted || token != _loadToken) return;
      if (!nearEnd) {
        setState(() => _position = target);
      }
    } catch (_) {
      // 起播初期 seek 失败时忽略，保持当前位置
    } finally {
      if (mounted && token == _loadToken) {
        _resumeTarget = target;
        _resumeAppliedAt = DateTime.now();
        _resumeResolved = true;
      }
    }
  }

  void _onDurationChanged(Duration duration) {
    _duration = duration;
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  /// 由 [HgVideoView] 在当前媒体真实首帧渲染完成后回调。
  void _onVideoFirstFrame() {
    if (!mounted || _firstFrameReady) return;
    _holdFrameTimer?.cancel();
    _holdFrameTimer = null;
    final startedAt = _timingStartedAt;
    if (startedAt != null) {
      final elapsed = DateTime.now().difference(startedAt);
      final bucket = _timingBucket;
      if (bucket == EpisodeSwitchKind.sameSeries.name ||
          bucket == EpisodeSwitchKind.crossSeries.name) {
        _metrics.recordSwitch(elapsed, bucket);
      } else {
        _metrics.recordStartup(elapsed, bucket);
      }
      _timingStartedAt = null;
    }
    _backoff.recordSuccess(_lineKey);
    if (_autoRetryCount > 0) {
      _metrics.recordAutoRetryRecovered();
      _autoRetryCount = 0;
    }
    setState(() {
      _firstFrameReady = true;
      _textureFrameReady = true;
      _holdPreviousFrame = false;
    });
    final originUrl = _originPlayUrl;
    if (originUrl == null || originUrl.isEmpty) return;
    final key = VideoPosterCache.keyFor(
      originUrl,
      mediaId: widget.id,
      episode: _ep,
    );
    if (VideoPosterCache.instance.peekByKey(key) == null) {
      unawaited(_player.cacheCurrentFrameAsPoster(key));
    }
  }

  void _scheduleAutoHide() {
    _cancelAutoHide();
    if (!_playing ||
        _loading ||
        _error != null ||
        !_showControls ||
        _completionHandled) {
      return;
    }
    if (_locked ||
        _boostActive ||
        _draggingSlider ||
        _seekDragActive ||
        _adjustMode != _AdjustMode.none ||
        _buffering) {
      return;
    }
    _hideTimer = Timer(_autoHideDelay, () {
      if (!mounted ||
          !_playing ||
          _draggingSlider ||
          _locked ||
          _completionHandled) {
        return;
      }
      if (_boostActive ||
          _seekDragActive ||
          _adjustMode != _AdjustMode.none ||
          _buffering) {
        return;
      }
      _setControlsVisible(false);
    });
  }

  void _cancelAutoHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  /// 控制按钮操作后重置自动隐藏计时
  void _bumpControls() {
    if (!_showControls) return;
    _scheduleAutoHide();
  }

  void _setControlsVisible(bool visible) {
    if (!mounted) return;
    if (_showControls != visible) {
      setState(() => _showControls = visible);
    }
    unawaited(_syncPlaybackSystemUi());
    if (visible) _bumpControls();
  }

  Future<void> _syncPlaybackSystemUi() => AppSystemUi.applyPlaybackOrientation(
    _landscape,
    controlsVisible: _showControls,
  );

  Future<void> _togglePlay() async {
    if (_player.isPlaying) {
      await _player.pause();
    } else {
      final d = _player.duration;
      final p = _player.position;
      if (d > Duration.zero && p >= d - const Duration(milliseconds: 500)) {
        await _player.seek(Duration.zero);
      }
      await _player.playOrPause();
    }
    _bumpControls();
  }

  // ---------------------------------------------------------------------------
  // 统一手势层：单击 = 控制层显隐，双击 = ±10s，长按 = 2× 倍速，
  // 横屏额外支持横滑 seek / 左半屏亮度 / 右半屏音量
  // ---------------------------------------------------------------------------

  void _onTapDown(TapDownDetails details) {
    _lastTapPos = details.localPosition;
  }

  /// 单击：
  /// - 竖屏对齐红果短剧：暂停并显示顶部返回/底部信息，再次单击恢复播放并
  ///   由控制层自动隐藏计时收起；右侧互动栏、底部标题与细进度条常驻不受影响。
  /// - 横屏：切换控制层显隐（锁屏态仅唤出解锁提示）。
  void _onScreenTap() {
    if (_loading || _error != null || !_firstFrameReady) return;
    if (_locked) {
      _toggleUnlockHint();
      return;
    }
    if (!_landscape) {
      unawaited(HapticFeedback.selectionClick());
      if (!_showControls) {
        _setControlsVisible(true);
        unawaited(_player.pause());
        return;
      }
      if (_player.isPlaying) {
        unawaited(_player.pause());
      } else {
        unawaited(_player.playOrPause());
        _bumpControls();
      }
      return;
    }
    if (_showControls) {
      _cancelAutoHide();
      _setControlsVisible(false);
    } else {
      _setControlsVisible(true);
    }
  }

  void _toggleUnlockHint() {
    _unlockHintTimer?.cancel();
    setState(() => _unlockHint = !_unlockHint);
    if (_unlockHint) {
      _unlockHintTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _unlockHint = false);
      });
    }
  }

  void _unlock() {
    _unlockHintTimer?.cancel();
    setState(() {
      _locked = false;
      _unlockHint = false;
      _showControls = true;
    });
    unawaited(_syncPlaybackSystemUi());
    _bumpControls();
  }

  void _lockScreen() {
    _cancelAutoHide();
    unawaited(HapticFeedback.selectionClick());
    _unlockHintTimer?.cancel();
    setState(() {
      _locked = true;
      _showControls = false;
      _unlockHint = false;
    });
    unawaited(_syncPlaybackSystemUi());
  }

  /// 双击：
  /// - 竖屏对齐红果短剧：点赞并弹出红心动效（已点赞时仅播放动效，不取消点赞）；
  /// - 横屏保留左半区快退 10 秒 / 右半区快进 10 秒，连续双击同侧累加秒数。
  void _onDoubleTap() {
    if (_locked ||
        _error != null ||
        _loading ||
        !_firstFrameReady ||
        _draggingSlider) {
      return;
    }
    if (!_landscape) {
      _onDoubleTapLike();
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final dx = _lastTapPos?.dx ?? width / 2;
    final left = dx < width / 2;
    final sameSide =
        _seekFlashLeft == left && (_seekFlashTimer?.isActive ?? false);
    final seconds = sameSide ? _seekFlashSeconds + 10 : 10;
    _seekFlashTimer?.cancel();
    _seekFlashLeft = left;
    _seekFlashSeconds = seconds;
    _seekFlashNonce++;
    _seekFlashTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() => _seekFlashLeft = null);
    });
    unawaited(HapticFeedback.lightImpact());
    _seekBy(left ? -10 : 10);
    if (mounted) setState(() {});
  }

  /// 竖屏双击点赞：弹出红心动效，并直接触发常驻互动栏的点赞按钮，
  /// 复用其乐观更新、计数、本地/远端同步与失败回滚，只点赞不取消点赞。
  void _onDoubleTapLike() {
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _heartPos = _lastTapPos;
      _heartNonce++;
    });
    _triggerInteractionLike();
    _bumpControls();
  }

  void _triggerInteractionLike() {
    final root = _interactionBarKey.currentContext as Element?;
    if (root == null) return;
    final likeLabel = Translations.of(context).mine.like;
    Element? likeNode;
    void findLike(Element element) {
      if (likeNode != null) return;
      final w = element.widget;
      if (w is Semantics &&
          (w.properties.label ?? '').startsWith(likeLabel)) {
        likeNode = element;
        return;
      }
      element.visitChildren(findLike);
    }

    findLike(root);
    final node = likeNode;
    if (node == null) return;
    // 已点赞时只播放红心动效，避免双击取消点赞
    var liked = false;
    VoidCallback? tap;
    void findAction(Element element) {
      if (liked || tap != null) return;
      final w = element.widget;
      if (w is Icon && w.icon == Icons.favorite_rounded) {
        liked = true;
        return;
      }
      if (w is InkWell && w.onTap != null) {
        tap = w.onTap;
        return;
      }
      element.visitChildren(findAction);
    }

    node.visitChildren(findAction);
    if (!liked) tap?.call();
  }

  void _cancelSeekFlash() {
    _seekFlashTimer?.cancel();
    _seekFlashTimer = null;
  }

  /// 长按：临时 2× 倍速，松手恢复页面所选 [_speed]。
  void _onLongPressStart(LongPressStartDetails details) {
    if (_locked || _error != null || _loading || !_videoReady) return;
    if (_boostActive) return;
    _cancelAutoHide();
    unawaited(HapticFeedback.lightImpact());
    setState(() => _boostActive = true);
    unawaited(_player.setSpeed(_boostSpeed));
  }

  void _onLongPressEnd([LongPressEndDetails? _]) {
    if (!_boostActive) return;
    setState(() => _boostActive = false);
    unawaited(_player.setSpeed(_speed));
    if (mounted) _bumpControls();
  }

  void _seekBy(int seconds) {
    if (_draggingSlider) return;
    final current = _player.position;
    final total = _player.duration;
    var target = current + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    unawaited(_player.seek(target));
    if (mounted) {
      setState(() => _position = target);
    }
    _persistProgress(force: true);
    _bumpControls();
  }

  // ---- 横屏全屏横向拖动 seek ----

  void _onSeekDragStart(DragStartDetails details) {
    if (_locked ||
        !_landscape ||
        _loading ||
        _error != null ||
        !_firstFrameReady) {
      return;
    }
    _seekDragArmed = true;
    _seekDragActive = false;
    _seekDragDelta = 0;
    _seekDragStartMs = _position.inMilliseconds.toDouble();
  }

  void _onSeekDragUpdate(DragUpdateDetails details) {
    if (!_seekDragArmed) return;
    _seekDragDelta += details.delta.dx;
    if (!_seekDragActive) {
      // 横滑超过 24dp 才触发，避免竖向调节时的横向抖动误 seek
      if (_seekDragDelta.abs() < 24) return;
      _seekDragActive = true;
      _draggingSlider = true;
      _cancelAutoHide();
    }
    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return;
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) return;
    final target = (_seekDragStartMs + _seekDragDelta / width * totalMs).clamp(
      0.0,
      totalMs.toDouble(),
    );
    setState(() => _position = Duration(milliseconds: target.round()));
  }

  Future<void> _onSeekDragEnd([DragEndDetails? _]) async {
    if (!_seekDragArmed) return;
    _seekDragArmed = false;
    if (!_seekDragActive) return;
    _seekDragActive = false;
    final target = _position;
    try {
      await _player.seek(target).timeout(const Duration(seconds: 2));
    } on TimeoutException {
      _syncPositionFromPlayer();
    } catch (_) {
      _syncPositionFromPlayer();
    } finally {
      _draggingSlider = false;
    }
    if (!mounted) return;
    _persistProgress(force: true);
    _bumpControls();
  }

  void _onSeekDragCancel() {
    _seekDragArmed = false;
    if (!_seekDragActive) return;
    _seekDragActive = false;
    _draggingSlider = false;
    // 取消的拖动不 seek，恢复为播放器当前位置
    _syncPositionFromPlayer();
  }

  // ---- 横屏左半屏亮度 / 右半屏音量 ----

  void _onVerticalDragStart(DragStartDetails details) {
    if (_locked ||
        !_landscape ||
        _loading ||
        _error != null ||
        !_firstFrameReady) {
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final isLeft = details.localPosition.dx < width / 2;
    _adjustHideTimer?.cancel();
    _cancelAutoHide();
    setState(() {
      _adjustMode = isLeft ? _AdjustMode.brightness : _AdjustMode.volume;
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_adjustMode == _AdjustMode.none) return;
    final height = MediaQuery.sizeOf(context).height;
    if (height <= 0) return;
    final delta = -details.delta.dy / (height * 0.7);
    if (_adjustMode == _AdjustMode.brightness) {
      final next = (_brightness + delta).clamp(0.08, 1.0);
      setState(() => _brightness = next);
    } else {
      final next = (_volume + delta).clamp(0.0, 1.0);
      setState(() => _volume = next);
      unawaited(_player.setVolume(next));
    }
  }

  void _onVerticalDragEnd([DragEndDetails? _]) {
    if (_adjustMode == _AdjustMode.none) return;
    _adjustHideTimer?.cancel();
    _adjustHideTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _adjustMode = _AdjustMode.none);
      _bumpControls();
    });
  }

  // ---- 进度条（竖屏细进度条 / 横屏滑块）共用 ----

  void _onSliderChangeStart(double valueMs) {
    _draggingSlider = true;
    _cancelAutoHide();
    if (mounted) {
      setState(() => _position = Duration(milliseconds: valueMs.round()));
    }
  }

  void _onSliderChanged(double valueMs) {
    if (mounted) {
      final target = Duration(milliseconds: valueMs.round());
      setState(() => _position = target);
    }
  }

  Future<void> _onSliderChangeEnd(double valueMs) async {
    final target = Duration(milliseconds: valueMs.round());
    if (mounted) {
      setState(() => _position = target);
    }
    try {
      // seek 必须有超时与错误兜底：若底层卡住，_draggingSlider 会永久为 true，
      // 之后所有位置回调都被丢弃，进度条与画面长期停在拖动值。
      await _player.seek(target).timeout(const Duration(seconds: 2));
    } on TimeoutException {
      _syncPositionFromPlayer();
    } catch (_) {
      _syncPositionFromPlayer();
    } finally {
      _draggingSlider = false;
    }
    if (!mounted) return;
    _persistProgress(force: true);
    _bumpControls();
  }

  void _syncPositionFromPlayer() {
    if (!mounted) return;
    setState(() => _position = _player.position);
  }

  void _setSpeed(double speed) {
    setState(() {
      _speed = speed;
      _boostActive = false;
    });
    unawaited(_player.setSpeed(speed));
    _bumpControls();
  }

  void _enterImmersiveMode() {
    unawaited(_syncPlaybackSystemUi());
  }

  void _restoreSystemUi() {
    AppSystemUi.restoreEdgeToEdge(
      portrait: !_landscape,
      controlsVisible: _showControls,
    );
  }

  // ---------------------------------------------------------------------------
  // 后台悬浮窗（Android PiP）
  // ---------------------------------------------------------------------------

  /// 同步「设置开关 + 正在播放 + 首帧已出」到原生层，控制自动进入 PiP，
  /// 并刷新画面宽高比。小窗只展示画面与控制由系统提供的关闭/回到应用按钮，
  /// 不向系统注册任何 App 自定义 PiP 操作。
  Future<void> _syncPipState() async {
    if (!mounted) return;
    final eligible =
        _store.backgroundPip &&
        _videoReady &&
        _playing &&
        _error == null;
    await PipService.instance.setPipEnabled(
      enabled: eligible,
      aspectWidth: _landscape ? 16 : 9,
      aspectHeight: _landscape ? 9 : 16,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_syncPipState());
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _persistProgress(force: true);
        if (_pipActive || PipService.instance.inPip) return;
        if (_store.backgroundPip && _videoReady && _playing && _error == null) {
          // 兜底：原生 onUserLeaveHint / autoEnterEnabled 尚未完成时主动进入
          unawaited(_enterBackgroundPip());
        } else {
          // 未开启悬浮窗播放：切后台暂停，避免后台继续出声
          unawaited(_player.pause());
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _enterBackgroundPip() async {
    if (!mounted || _pipActive || !_store.backgroundPip) return;
    if (!_videoReady || !_playing || _error != null) return;
    // 主动兜底进入 PiP 前先收起 Flutter 控制层：系统进入动画会截取当前画面，
    // 先收起可避免小窗里残留与系统 PiP 按钮重复的播放控件/进度条/互动栏。
    _onPipModeChanged(true);
    final entered = await PipService.instance.enterPip();
    if (entered || !mounted || PipService.instance.inPip) return;
    // 原生侧报告已在 PiP 中（例如自动进入抢先完成）时同样保持小窗态
    if (await PipService.instance.isInPip()) return;
    if (!mounted || PipService.instance.inPip) return;
    // 未能进入 PiP（设备不支持/系统拒绝）：恢复全屏控制层
    _onPipModeChanged(false);
  }

  void _onPipModeChanged(bool active) {
    if (!mounted || _pipActive == active) return;
    setState(() => _pipActive = active);
    if (active) {
      _cancelAutoHide();
    } else {
      _bumpControls();
    }
    unawaited(_syncPipState());
  }

  void _onAppStopped() {
    if (!mounted || _pipActive || PipService.instance.inPip) return;
    _persistProgress(force: true);
    _flushPlayingDuration();
    unawaited(_player.pause());
    unawaited(_syncPipState());
  }

  // ---------------------------------------------------------------------------
  // 横竖屏切换
  // ---------------------------------------------------------------------------

  Future<void> _toggleOrientation() => _applyOrientation(!_landscape);

  Future<void> _applyOrientation(bool landscape) async {
    if (!_store.followPhoneRotation) return;
    if (_landscape == landscape) return;
    _cancelAutoHide();
    _seekFlashLeft = null;
    _adjustHideTimer?.cancel();
    setState(() {
      _landscape = landscape;
      // 旋转过渡与首次进入一致：先展示控制层（播放中 3 秒后自动收起）
      _showControls = true;
      _locked = false;
      _unlockHint = false;
      _adjustMode = _AdjustMode.none;
    });
    unawaited(_syncPlaybackSystemUi());
    if (landscape) {
      await AppSystemUi.lockLandscape();
    } else {
      await AppSystemUi.lockPortrait();
    }
    if (!mounted) return;
    await _syncPlaybackSystemUi();
    if (!mounted) return;
    unawaited(_syncPipState());
    _bumpControls();
  }

  /// 返回操作：横屏时先退回竖屏，再次返回才离开播放页
  void _handleBack() {
    if (_landscape) {
      unawaited(_applyOrientation(false));
    } else {
      context.router.maybePop();
    }
  }

  /// 键盘快捷键：方向键（← → ↑ ↓）切换横竖屏
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!_store.followPhoneRotation) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isArrow =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (!isArrow) return KeyEventResult.ignored;
    unawaited(_toggleOrientation());
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------------------
  // 选集 / 评论
  // ---------------------------------------------------------------------------

  Future<void> _openEpisodeDrawer() async {
    _bumpControls();
    final episodes = _detail?.episodes ?? const <EpisodeItem>[];
    final total = episodes.isNotEmpty
        ? episodes.length
        : (_detail?.episodeCount ?? 0);
    if (total <= 0) return;
    final items = episodes.isNotEmpty
        ? episodes
        : List<EpisodeItem>.generate(total, (i) => EpisodeItem(epNum: i + 1));
    _cancelAutoHide();
    final currentIndex = _episodeNumbers.indexOf(_ep);
    final watched = <int>{
      if (currentIndex > 0) ..._episodeNumbers.take(currentIndex),
    };
    final picked = await showEpisodeDrawer(
      context,
      items: items,
      currentEp: _ep,
      landscape: _landscape,
      watched: watched,
    );
    if (!mounted) return;
    // 弹层关闭后把焦点还给页面，保证方向键快捷键继续可用
    _keyFocus.requestFocus();
    if (picked != null && picked != _ep) {
      _switchEpisode(picked);
    } else {
      _bumpControls();
    }
  }

  /// 评论弹窗：打开期间暂停控制栏自动隐藏，关闭后恢复键盘焦点
  Future<void> _openCommentSheet() async {
    _cancelAutoHide();
    await showCommentSheet(context, videoId: widget.id, ep: _ep);
    if (!mounted) return;
    _keyFocus.requestFocus();
    _bumpControls();
  }

  void _onMoreSelected(String value) {
    if (value.startsWith('speed:')) {
      final speed = double.tryParse(value.substring('speed:'.length));
      if (speed != null) _setSpeed(speed);
    } else {
      switch (value) {
        case 'autoNext':
          unawaited(_store.setAutoPlayNext(!_store.autoPlayNext));
          setState(() {});
        case 'comment':
          unawaited(_openCommentSheet());
        case 'landscape':
          unawaited(_applyOrientation(true));
        case 'portrait':
          unawaited(_applyOrientation(false));
      }
    }
    _bumpControls();
  }

  bool _detailBool(List<String> keys) {
    final detail = _detail;
    if (detail == null) return false;
    final json = detail.toJson();
    final state = json['interaction'] is Map
        ? Map<String, dynamic>.from(json['interaction'] as Map)
        : json;
    for (final key in keys) {
      final v = state[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String && (v == '1' || v.toLowerCase() == 'true')) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    // 悬浮窗模式只保留视频画面：关闭/回到应用由系统 PiP 自带按钮提供，
    // 不渲染播放器控制层，避免与系统按钮重复
    final showChrome = !_pipActive;
    final gesturesEnabled = showChrome && _gesturesEnabled;
    final topPad = MediaQuery.paddingOf(context).top;

    return PopScope(
      canPop: !_landscape,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _landscape) _handleBack();
      },
      child: Focus(
        focusNode: _keyFocus,
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 亮度遮罩：左半屏上下滑时压低画面亮度，不改系统亮度设置
              if (_brightness < 1.0)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: ((1 - _brightness) * 0.75).clamp(0.0, 0.75),
                    ),
                  ),
                ),
              // 统一手势层：包在 PageView 外层，与纵向翻页同场竞技；
              // 单击 / 双击 / 长按在横竖屏两种布局间共用同一套语义。
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: gesturesEnabled ? _onTapDown : null,
                onTap: gesturesEnabled ? _onScreenTap : null,
                onDoubleTap: gesturesEnabled ? _onDoubleTap : null,
                onLongPressStart: gesturesEnabled ? _onLongPressStart : null,
                onLongPressEnd: gesturesEnabled ? _onLongPressEnd : null,
                onLongPressCancel: gesturesEnabled ? _onLongPressEnd : null,
                // 横屏：整屏横滑 seek（超过 24dp 生效）
                onHorizontalDragStart: gesturesEnabled && _landscape
                    ? _onSeekDragStart
                    : null,
                onHorizontalDragUpdate: gesturesEnabled && _landscape
                    ? _onSeekDragUpdate
                    : null,
                onHorizontalDragEnd: gesturesEnabled && _landscape
                    ? _onSeekDragEnd
                    : null,
                onHorizontalDragCancel: gesturesEnabled && _landscape
                    ? _onSeekDragCancel
                    : null,
                // 横屏：左半屏上下滑亮度、右半屏上下滑音量
                onVerticalDragStart: gesturesEnabled && _landscape
                    ? _onVerticalDragStart
                    : null,
                onVerticalDragUpdate: gesturesEnabled && _landscape
                    ? _onVerticalDragUpdate
                    : null,
                onVerticalDragEnd: gesturesEnabled && _landscape
                    ? _onVerticalDragEnd
                    : null,
                onVerticalDragCancel: gesturesEnabled && _landscape
                    ? _onVerticalDragEnd
                    : null,
                child: _buildStage(context),
              ),
              // 缓冲 / 首帧 loading：不拦截手势与控制层交互
              if (showChrome &&
                  _error == null &&
                  (_loading || !_firstFrameReady || _buffering))
                const IgnorePointer(
                  child: Center(
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white70,
                        ),
                      ),
                    ),
                  ),
                ),
              // 自动重试超过 1 次后的轻量「重连中」提示：不拦截控制层手势
              if (showChrome &&
                  _autoRetryCount > 1 &&
                  _error == null &&
                  _loading)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topPad + 56,
                  child: IgnorePointer(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white70,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t.player.reconnecting,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // 双击快进/快退半屏反馈
              if (showChrome)
                Positioned.fill(
                  child: SeekFlash(
                    left: _locked ? null : _seekFlashLeft,
                    seconds: _seekFlashSeconds,
                    nonce: _seekFlashNonce,
                  ),
                ),
              // 长按 2× 倍速胶囊（顶部居中）
              if (showChrome)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topPad + 14,
                  child: Center(
                    child: BoostCapsule(
                      visible: _boostActive,
                      speed: _boostSpeed,
                      label: t.feed.longPressSpeed,
                    ),
                  ),
                ),
              // 亮度 / 音量调节浮层
              if (showChrome)
                Align(
                  alignment: const Alignment(0, -0.2),
                  child: VerticalAdjustIndicator(
                    visible: _adjustMode != _AdjustMode.none,
                    icon: _adjustMode == _AdjustMode.volume
                        ? Icons.volume_up_rounded
                        : Icons.brightness_6_rounded,
                    label: _adjustMode == _AdjustMode.volume
                        ? t.player.volume
                        : t.player.brightness,
                    value: _adjustMode == _AdjustMode.volume
                        ? _volume
                        : _brightness,
                  ),
                ),
              // 控制层门控：竖屏右侧互动栏与底部信息/进度常驻，横屏统一自动隐藏
              if (showChrome)
                PlayerControlOverlay(
                  showControls: _showControls,
                  landscape: _landscape,
                  locked: _locked,
                  chrome: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_landscape)
                        _buildLandscapeChrome(context, t)
                      else
                        _buildPortraitChrome(context, t),
                      if (_endGuidanceVisible)
                        _buildEndGuidance(t)
                      else if (_earlyHintVisible &&
                          !_autoNext.active &&
                          !_locked)
                        _buildEarlyRecommendationHint(t),
                    ],
                  ),
                  portraitInteractionBar: _landscape
                      ? null
                      : _buildPortraitInteractionBar(context),
                  portraitBottomInfo: _landscape
                      ? null
                      : _buildPortraitBottomInfo(context, t),
                  portraitHeartBurst: _heartNonce > 0
                      ? LikeHeartBurst(
                          key: ValueKey(_heartNonce),
                          position: _heartPos,
                        )
                      : null,
                ),
              // 片尾自动连播倒计时浮层：独立挂在控制层门控之外，倒计时期间始终可见
              if (showChrome && _autoNext.active && !_locked)
                _buildAutoNextBanner(t),
              // 锁屏态：仅保留单击唤出的「点击解锁」提示
              if (showChrome && _locked)
                Positioned(
                  left: 16,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: UnlockHintPill(
                      visible: _unlockHint,
                      label: t.player.unlock,
                      onTap: _unlock,
                    ),
                  ),
                ),
              if (showChrome && _error != null)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black54,
                    child: _buildErrorOverlay(t),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 加载垫底：纯黑 / 深色渐变，不再使用封面作加载占位。
  Widget _buildLoadingBackdrop() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF141418), Colors.black],
        ),
      ),
    );
  }

  Widget _buildStage(BuildContext context) {
    if (_pageController == null || _episodeNumbers.isEmpty) {
      // 详情未加载完成时的深色垫底（不使用封面做加载封面）
      return _buildLoadingBackdrop();
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification) {
          final target = _pageIndexFor(_ep);
          if (_textureIndex != target) {
            setState(() {
              _textureIndex = target;
              _textureFrameReady = _firstFrameReady;
            });
          }
        }
        return false;
      },
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        // 横屏使用剧集控制栏布局、锁屏时禁用翻页；
        // 竖屏刷短剧：位移超过 25% 屏高或松手速度 > 800px/s 才切集
        physics: _landscape || _locked
            ? const NeverScrollableScrollPhysics()
            : const ShortDramaPagePhysics(parent: PageScrollPhysics()),
        onPageChanged: _onPageChanged,
        itemCount: _episodeNumbers.length,
        itemBuilder: (context, index) => _buildEpisodePage(index),
      ),
    );
  }

  /// 每一集 item 只承载画面：深色渐变垫底 + 持有纹理的 [HgVideoView]。
  /// 滑动切集时离屏页按 1.0→0.95 缩放（切集过渡）。
  /// 控制层全部提升到页面级浮层，滑动过程中保持稳定不随 item 位移。
  Widget _buildEpisodePage(int index) {
    final isTextureItem = index == _textureIndex;
    // 同剧切集交接期间保留上一集最后一帧，超时或新集首帧后解除
    final holdFrame = isTextureItem && _holdPreviousFrame;

    final page = Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(child: _buildLoadingBackdrop()),
        // 视频播放画面与持有纹理的 item 绑定：切集/滑动时随 item 动态创建与释放
        if (isTextureItem)
          IgnorePointer(
            child: HgVideoView(
              key: _videoKey,
              service: _player,
              // 不写死 fit：按视频真实展示比例（videoParams 含旋转元数据）、
              // 本控件容器比例与横竖屏布局自动判定，优先不裁切真实画面。
              // 旧实现「横屏 contain / 竖屏 cover」会在竖屏手机上裁掉竖屏
              // 短剧左右画面、大幅裁切横屏视频。
              landscape: _landscape,
              // 视频自带 poster / 关键帧：仅当前纹理项主动获取，离屏与同剧旧帧交接期
              // 只显示已有内存缓存，避免快速切集拉起额外解码器或闪回封面。
              poster: (_originPlayUrl ?? '').isEmpty
                  ? null
                  : VideoPoster(
                      videoUrl: _originPlayUrl!,
                      mediaId: widget.id,
                      episode: _episodeNumbers[index],
                      fit: BoxFit.contain,
                      enabled: isTextureItem && !holdFrame,
                    ),
              mediaKey: _textureIndex,
              holdPreviousFrame: holdFrame,
              onFirstFrame: _onVideoFirstFrame,
            ),
          ),
      ],
    );

    final controller = _pageController;
    if (controller == null) return page;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        double delta = 0;
        if (controller.positions.isNotEmpty) {
          final position = controller.positions.first;
          final pagePos =
              controller.page ??
              (position.viewportDimension > 0
                  ? position.pixels / position.viewportDimension
                  : index.toDouble());
          delta = (pagePos - index).abs().clamp(0.0, 1.0);
        }
        return Transform.scale(scale: 1 - 0.05 * delta, child: child);
      },
      child: page,
    );
  }

  Widget _buildErrorOverlay(Translations t) {
    // 源地址失效/下线/鉴权失败时重试同一个 URL 不会成功，改为引导换集或返回；
    // 非内容层错误额外提供「切换线路重试」（强制重测线路 + 重新取链）。
    final retryable = _errorRetryable;
    final nextEp = retryable ? null : _adjacentEpisode(1);
    final canSwitchLine =
        _lastRecoveryPlan == null || _lastRecoveryPlan!.category != 'content';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.white54),
            const SizedBox(height: 12),
            Text(
              retryable ? (_error ?? t.common.error) : t.player.unavailable,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            if (retryable)
              FilledButton(onPressed: _retry, child: Text(t.player.retry))
            else if (nextEp != null)
              FilledButton(
                onPressed: () => _switchEpisode(nextEp),
                child: Text(t.player.next),
              ),
            if (canSwitchLine) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => unawaited(_retrySwitchLine()),
                child: Text(t.player.switchLineRetry),
              ),
            ],
            if (!retryable) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: _handleBack,
                child: Text(MaterialLocalizations.of(context).backButtonTooltip),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 竖屏 · 刷短剧模式
  // ---------------------------------------------------------------------------

  /// 竖屏可淡出控制层：顶部返回 + 上下渐变 + 中央播放/暂停。
  Widget _buildPortraitChrome(BuildContext context, Translations t) {
    final detail = _detail;
    final pad = MediaQuery.paddingOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 顶部轻压暗
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: pad.top + 96,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // 返回
        Positioned(
          left: 8,
          top: pad.top + 4,
          child: PlayerGlassButton(
            icon: Icons.arrow_back_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: _handleBack,
          ),
        ),
        // 更多：倍速 / 自动连播 / 评论 / 横屏
        Positioned(
          right: 8,
          top: pad.top + 4,
          child: PlayerPortraitMoreMenu(
            t: t,
            speed: _speed,
            playbackSpeeds: HgApiConfig.playbackSpeeds,
            autoPlayNext: _store.autoPlayNext,
            showLandscape: _store.followPhoneRotation,
            onSelected: _onMoreSelected,
          ),
        ),
        // 底部信息区渐变遮罩（transparent → 0.55，高 180dp）
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // 中央播放/暂停（控制层可见时）：单击由 [_onScreenTap] 处理暂停/恢复
        if (detail != null && !_buffering)
          Center(
            child: PlayerPlayPauseButton(
              playing: _playing,
              size: 60,
              onTap: () => unawaited(_togglePlay()),
            ),
          ),
      ],
    );
  }

  /// 竖屏常驻右侧竖向互动栏（点赞 / 收藏 / 评论 / 选集 + 作者入口）。
  /// 独立挂在页面级浮层，不受 [_showControls] 门控，播放中自动隐藏控制层时
  /// 收藏/点赞/评论/选集依然可见可点，对齐红果短剧竖屏交互。
  Widget _buildPortraitInteractionBar(BuildContext context) {
    final detail = _detail;
    if (detail == null) return const SizedBox.shrink();
    final pad = MediaQuery.paddingOf(context);
    return Positioned(
      key: const Key('player-portrait-interaction-bar'),
      right: 8,
      top: pad.top + 56,
      bottom: pad.bottom + 136,
      child: Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          // 拦截点击避免穿透误触暂停；控制层隐藏时仍保持 ignoring=false
          child: IgnorePointer(
            ignoring: false,
            child: InteractionBar(
              key: _interactionBarKey,
              videoId: widget.id,
              ep: _ep,
              initialLiked: _detailBool(const ['liked', 'is_liked']),
              initialCollected: _detailBool(const [
                'collected',
                'is_collected',
              ]),
              likeCount: detail.like,
              collectCount: detail.collect,
              commentCount: detail.commentCount,
              authorId: detail.authorId,
              authorName: detail.authorName,
              authorAvatar: detail.authorAvatar,
              title: detail.title,
              cover: detail.cover,
              score: detail.score,
              episodeCount: detail.episodeCount,
              categoryName: detail.cateId,
              tags: detail.tags,
              dark: true,
              compact: true,
              vertical: true,
              showRating: false,
              onAction: _bumpControls,
              onCommentTap: () => unawaited(_openCommentSheet()),
              onEpisodeTap: () => unawaited(_openEpisodeDrawer()),
            ),
          ),
        ),
      ),
    );
  }

  /// 竖屏常驻底部信息区：集数 + 剧名 + 剧集进度点 + 贴底细进度条。
  /// 信息文案 IgnorePointer 不挡画面单击；细进度条保持可拖动 seek。
  Widget _buildPortraitBottomInfo(BuildContext context, Translations t) {
    final detail = _detail;
    if (detail == null) return const SizedBox.shrink();
    final accent = Theme.of(context).colorScheme.primary;
    final pad = MediaQuery.paddingOf(context);
    final total = _episodeNumbers.isNotEmpty
        ? _episodeNumbers.length
        : (detail.episodeCount ?? 0);
    final currentIndex = _episodeNumbers.indexOf(_ep);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 常驻浅压暗，保证控制层淡出后底部标题仍清晰
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.36),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 92,
          bottom: pad.bottom + 36,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t.myList.episodePrefix} $_ep ${t.myList.episodeSuffix} · ${detail.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    shadows: [Shadow(offset: Offset(0, 1), blurRadius: 3)],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (total > 0)
                      EpisodeDots(
                        index: currentIndex >= 0 ? currentIndex : 0,
                        total: total,
                        color: accent,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      total > 0 ? '$_ep/$total' : '$_ep',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // 贴底细进度条（热区 32dp，避让手势条）
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: EdgeInsets.only(bottom: pad.bottom),
            child: ThinProgressBar(
              position: _position,
              duration: _duration,
              activeColor: accent,
              onSeekStart: _onSliderChangeStart,
              onSeekPreview: _onSliderChanged,
              onSeekEnd: _onSliderChangeEnd,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 横屏 · 剧集播放模式
  // ---------------------------------------------------------------------------

  Widget _buildLandscapeChrome(BuildContext context, Translations t) {
    final detail = _detail;
    final accent = Theme.of(context).colorScheme.primary;

    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 12),
      child: Stack(
        children: [
          // 顶部栏：返回 + 标题 · 集数 + 退出横屏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      PlayerGlassButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onTap: _handleBack,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${detail?.title ?? ''} · ${t.myList.episodePrefix} $_ep ${t.myList.episodeSuffix}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(offset: Offset(0, 1), blurRadius: 3),
                            ],
                          ),
                        ),
                      ),
                      if (_store.followPhoneRotation)
                        PlayerGlassButton(
                          icon: Icons.fullscreen_exit_rounded,
                          tooltip: t.player.portrait,
                          onTap: () => unawaited(_applyOrientation(false)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 底部控制栏：进度条在上、按钮行在下（自适应窄横屏，避免 overflow）
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.72),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                LandscapeControlBar(
                  position: _position,
                  duration: _duration,
                  accent: accent,
                  playing: _playing,
                  speed: _speed,
                  playbackSpeeds: HgApiConfig.playbackSpeeds,
                  episodesLabel: t.detail.episodes,
                  lockLabel: t.player.lock,
                  speedLabel: t.player.speed,
                  moreLabel: t.player.more,
                  commentLabel: kInteractionComments,
                  backLabel: t.player.portrait,
                  showBackItem: _store.followPhoneRotation,
                  onPlayPause: () => unawaited(_togglePlay()),
                  onSeekStart: _onSliderChangeStart,
                  onSeekPreview: _onSliderChanged,
                  onSeekEnd: _onSliderChangeEnd,
                  onSpeedSelected: _setSpeed,
                  onEpisodesTap: () => unawaited(_openEpisodeDrawer()),
                  onPrevEpisode: _adjacentEpisode(-1) == null
                      ? null
                      : () => _switchEpisode(_adjacentEpisode(-1)!),
                  onNextEpisode: _adjacentEpisode(1) == null
                      ? null
                      : () => _switchEpisode(_adjacentEpisode(1)!),
                  canPrevEpisode: _adjacentEpisode(-1) != null,
                  canNextEpisode: _adjacentEpisode(1) != null,
                  onLockTap: _lockScreen,
                  onMoreSelected: _onMoreSelected,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _loadToken++;
    _nearEndPrefetch.clear();
    // 先摘监听再释放，避免 dispose 期间 cancel 通知触发 setState
    _autoNext.removeListener(_onAutoNextChanged);
    _autoNext.dispose();
    _cancelAutoHide();
    _cancelSeekFlash();
    _unlockHintTimer?.cancel();
    _adjustHideTimer?.cancel();
    _holdFrameTimer?.cancel();
    _recoveryTimer?.cancel();
    _flushPlayingDuration();
    final bufferingSince = _bufferingSince;
    if (bufferingSince != null) {
      _metrics.recordBuffering(
        DateTime.now().difference(bufferingSince),
        Duration.zero,
      );
      _bufferingSince = null;
    }
    _metrics.stopPeriodicLogging();
    _cancelBoost();
    // 退出前落盘当前观看进度，并恢复屏幕方向策略
    _persistProgress(force: true);
    _completedSub?.cancel();
    _playingSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _bufferingSub?.cancel();
    _errorSub?.cancel();
    _stallWatchdog.reset();
    _pipModeSub?.cancel();
    _appStoppedSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(PipService.instance.setPipEnabled(enabled: false));
    if (PipService.instance.inPip) {
      unawaited(PipService.instance.exitPip());
    }
    _pageController?.dispose();
    _player.pause();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _restoreSystemUi();
    _keyFocus.dispose();
    super.dispose();
  }
}

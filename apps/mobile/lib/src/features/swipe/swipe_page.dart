import 'dart:async';
import 'dart:math';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../services/media_prefetch_service.dart';
import '../../utils/system_ui.dart';
import '../../widgets/common.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';
import '../../widgets/interaction_sync.dart';
import '../shell/shell_scope.dart';
import 'swipe_feed_loader.dart';
import 'swipe_progress_bar.dart';

/// 刷短剧 Tab：竖滑推荐信息流（竖滑切换 + 沉浸播放）。
///
/// 作为 [MainShellPage] 的嵌套 Tab 路由（`SwipeRoute`）由 AutoTabsRouter 承载：
/// - 是否处于前台由当前 `TabsRouter.activeIndex` 判断（非激活时暂停播放/只预热）；
/// - 退出全屏（左上角返回）通过 [ShellTabsScope.onExitSwipe] 回到上一个 Tab；
/// - 数据源优先使用 [FeedPrefetcher.cachedFirstPage]（启动预取），再随机选
///   `/api/feed/recommend` 页并打乱；滑动接近末尾时按页码循环追加并去重；
/// - 当前页负责播放：先展示封面 poster，解析到播放地址后视频画面随 PageView
///   一起上下连贯移动并淡入；切页会暂停并重置，新页按本地续播进度从对应集/位置开始；
/// - 长按倍速 2.0x，松手恢复 1.0x；双击暂停/继续，单击显隐信息层；
/// - 底部进度条拖动/长按拖动实时预览时间气泡，松手才 seek；
/// - 当前视频第 1 集自然播完时跳转到播放器页并开启自动连播；其余集播完连播下一集，
///   下一集解析失败或已超过总集数则自动滑到下一个视频；
/// - 播放中每约 2 秒保存一次进度，切页 / 暂停 / 切 Tab / dispose 时也会保存。
@RoutePage()
class SwipePage extends ConsumerStatefulWidget {
  const SwipePage({super.key});

  @override
  ConsumerState<SwipePage> createState() => _SwipePageState();
}

class _SwipePageState extends ConsumerState<SwipePage> with RouteAware {
  static const double _defaultSpeed = 1.0;
  static const double _boostSpeed = 2.0;

  late final PlayerService _player;
  late final HuangguoRepository _repo;
  late final FeedPrefetcher _feed;
  late final MediaPrefetchService _mediaPrefetch;
  late final CacheService _cache;
  late final HgRuntimeConfig _config;

  // ---------------- 前台状态（由 TabsRouter.activeIndex 驱动） ----------------
  bool _active = false;
  bool _activeInitialized = false;

  /// 有路由压在刷短剧页之上（详情 / 播放器）时暂时脱离 PlayerService 事件处理，
  /// 避免两个页面同时响应全局单例的播放事件
  bool _overlayActive = false;
  bool _overlayResumePending = false;

  /// 上层全屏路由返回后，PlayerPage.dispose 会晚于 push future 调用
  /// PlayerService.pause()；标记一次「被延迟暂停时再恢复」以避免返回后停在暂停态。
  bool _resumeAfterOverlayPop = false;
  Timer? _resumeAfterOverlayTimer;
  ModalRoute<dynamic>? _subscribedRoute;
  int _swipeIndex = 2;
  TabsRouter? _tabsRouter;

  final PageController _pageController = PageController();

  // ---------------- 列表数据 ----------------
  final List<VideoCard> _items = [];

  /// 当前视频的作者与互动状态（详情接口异步补齐作者头像/ID）
  final Map<String, _SwipeVideoMeta> _meta = {};
  int _currentIndex = 0;

  /// 当前持有视频纹理的 item 下标。
  /// 与 [_currentIndex] 分离：滑动超过半页即切换播放目标，但视频纹理要等
  /// 滑动结束才迁移到新 item，避免手势中途旧 item 闪现封面。
  int _textureIndex = 0;

  /// 持有视频纹理的 item 是否已确认真实首帧（独立于当前播放目标）。
  bool _textureFrameReady = false;
  int _nextPage = 2;
  int _knownPages = 1;
  bool _hasMore = true;
  bool _loadingInitial = true;
  bool _fetchingFirst = false;
  bool _loadingMore = false;
  Object? _loadError;

  // ---------------- 当前播放状态 ----------------
  int _loadToken = 0;
  String? _activeVideoId;
  int _activeEp = 1;
  String? _activeUrl;

  /// 已解析出的原始播放地址（未过本地代理），按 视频ID:集数 供 VideoPoster 使用稳定缓存 key。
  final Map<String, String> _originPosterUrls = <String, String>{};
  Duration? _pendingStartAt;

  /// 起播续播目标与落地时间：open/seek 期间 libmpv 可能短暂回传 0，
  /// 需要在时长就绪后补一次 seek，并避免这段时间把低位写回进度。
  Duration? _resumeTarget;
  DateTime? _resumeAppliedAt;
  bool _resolving = false;
  bool _videoReady = false;
  bool _firstFrameReady = false;
  Object? _playError;
  bool _ended = false;
  bool _isPlaying = false;

  /// 首帧之后的播放中缓冲状态：展示轻量指示器，避免网络抖动被误判为卡死
  bool _buffering = false;
  bool _advancingNext = false;

  // ---------------- 手势 / 覆盖层 ----------------
  bool _showControls = true;
  bool _landscape = false;
  Timer? _controlsTimer;
  bool _speedBoost = false;
  final double _speed = _defaultSpeed;
  bool _showHint = false;
  bool _hintDone = false;
  Timer? _hintTimer;
  bool _showNoMoreHint = false;
  Timer? _noMoreTimer;

  // ---------------- 进度保存节流 ----------------
  DateTime? _lastSavedAt;

  // ---------------- 预加载（后续 1~2 个视频 / 片尾前触发） ----------------
  final Set<String> _nearEndPrefetch = <String>{};

  // ---------------- 订阅 ----------------
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<InteractionEvent>? _interactionSub;

  VideoCard? get _currentVideo {
    if (_currentIndex < 0 || _currentIndex >= _items.length) return null;
    return _items[_currentIndex];
  }

  /// 真实首帧已渲染完成，才展示控制层与互动层。
  /// 首帧之前视频画面层保持透明，由 PageView 项目自身的封面铺底，避免黑屏闪烁。
  bool get _controlsReady =>
      _videoReady && !_resolving && _activeUrl != null && _firstFrameReady;

  @override
  void initState() {
    super.initState();
    _player = GetIt.I<PlayerService>();
    _repo = GetIt.I<HuangguoRepository>();
    _feed = GetIt.I<FeedPrefetcher>();
    _mediaPrefetch = GetIt.I<MediaPrefetchService>();
    _cache = GetIt.I<CacheService>();
    _config = GetIt.I<HgRuntimeConfig>();
    _isPlaying = _player.isPlaying;

    unawaited(
      AppSystemUi.applyRotationPreference(
        GetIt.I<TokenStore>().followPhoneRotation,
      ),
    );
    unawaited(_player.init());
    _bindPlayerStreams();
    _interactionSub = InteractionSync.instance.stream.listen(_onInteractionSync);

    // 启动预取的首屏：同步写入字段，首帧即可渲染，不闪 loading
    final cached = _feed.cachedFirstPage;
    if (cached != null && cached.items.isNotEmpty) {
      _applyFirstPage(cached);
      _loadingInitial = false;
    }
    unawaited(_bootstrap());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (_landscape != landscape) {
      _landscape = landscape;
      _showControls = !landscape;
      _controlsTimer?.cancel();
      _syncSwipeSystemUi(controlsVisible: _showControls);
    }
    final scope = ShellTabsScope.maybeOf(context);
    _swipeIndex = scope?.swipeIndex ?? 2;
    final tabs = AutoTabsRouter.of(context);
    if (!identical(tabs, _tabsRouter)) {
      _tabsRouter?.removeListener(_onTabsChanged);
      _tabsRouter = tabs;
      tabs.addListener(_onTabsChanged);
    }
    final route = ModalRoute.of(context);
    if (!identical(route, _subscribedRoute)) {
      if (_subscribedRoute != null) {
        AppRouter.routeObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      if (route != null) {
        AppRouter.routeObserver.subscribe(this, route);
      }
    }
    _syncActive();
  }

  /// 仅在主壳为栈顶且没有全屏路由覆盖时写系统 UI，避免与播放器页的沉浸态互相覆盖。
  void _syncSwipeSystemUi({bool? controlsVisible}) {
    if (_overlayActive || !(ModalRoute.isCurrentOf(context) ?? true)) return;
    unawaited(
      AppSystemUi.setShellImmersive(
        _active,
        portrait: !_landscape,
        controlsVisible: controlsVisible,
      ),
    );
  }

  @override
  void didPopNext() {
    // 上层路由（播放器 / 详情）开始 pop：延迟到下一帧再恢复本页播放与沉浸态，
    // 配合 _resumeAfterOverlayPop 兜住 PlayerPage.dispose 的延迟 pause。
    if (!mounted || !_active || _overlayActive) return;
    _syncSwipeSystemUi();
    _scheduleOverlayResume();
  }

  /// 延迟到下一帧恢复播放，避开 Navigator.pop 的构建/通知阶段。
  void _scheduleOverlayResume() {
    if (!mounted || !_active || _overlayActive || _ended || _overlayResumePending) {
      return;
    }
    _overlayResumePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _overlayResumePending = false;
      if (!_active || _overlayActive || _ended) return;
      if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
      _syncSwipeSystemUi();
      _onBecameActive();
    });
  }

  void _onTabsChanged() {
    if (!mounted) return;
    _syncActive();
  }

  /// 根据 TabsRouter 当前索引判断本 Tab 是否在前台，并处理激活/失活切换
  void _syncActive() {
    final active =
        _tabsRouter == null || _tabsRouter!.activeIndex == _swipeIndex;
    if (!_activeInitialized) {
      _activeInitialized = true;
      _active = active;
      if (active) _maybeShowHint();
      return;
    }
    if (_active == active) return;
    _active = active;
    if (active) {
      _maybeShowHint();
      // 避免在 build / 通知阶段同步 setState：下一微任务再恢复播放
      scheduleMicrotask(() {
        if (mounted && _active) {
          _onBecameActive();
        }
      });
    } else {
      _onBecameInactive();
    }
  }

  /// 统一托管压在刷短剧之上的全屏导航：
  /// 无论进度保存、暂停或路由 push 哪一步失败/取消，_overlayActive 都会复位，
  /// 避免吞掉后续点击导致「点画面进不去播放器」；返回后延迟恢复本页播放。
  Future<void> _openOverlayRoute(Future<void> Function() body) async {
    if (!mounted || !_active || _overlayActive) return;
    _overlayActive = true;
    var completed = false;
    try {
      await body();
      completed = true;
    } finally {
      _overlayActive = false;
      if (completed && mounted && _active) {
        _resumeAfterOverlayPop = true;
        _resumeAfterOverlayTimer?.cancel();
        _resumeAfterOverlayTimer = Timer(const Duration(seconds: 1), () {
          _resumeAfterOverlayPop = false;
        });
      }
    }
    _scheduleOverlayResume();
  }

  void _clearOverlayResumeGuard() {
    _resumeAfterOverlayPop = false;
    _resumeAfterOverlayTimer?.cancel();
    _resumeAfterOverlayTimer = null;
  }

  /// 直接点击视频：保存当前剧集位置并进入播放器页继续播放。
  Future<void> _openPlayer(VideoCard video) =>
      _openOverlayRoute(() async {
        await _persistProgressAsync();
        await _player.pause();
        if (!context.mounted) return;
        await context.router.push(PlayerRoute(id: video.id, ep: _activeEp));
      });

  void _bindPlayerStreams() {
    // 当前集播放结束事件（media_kit：Player.stream.completed）
    _completedSub = _player.player.stream.completed.listen(_onCompleted);
    _playingSub = _player.playingStream.listen(_onPlayingChanged);
    _positionSub = _player.positionStream.listen(_onPositionTick);
    _bufferingSub = _player.bufferingStream.listen(_onBufferingChanged);
  }

  void _onBufferingChanged(bool buffering) {
    if (!mounted || _buffering == buffering) return;
    setState(() => _buffering = buffering);
  }

  /// 由 [HgVideoView] 在真实首帧渲染完成后回调。
  /// videoParams 只代表解复用器拿到参数，早于原生 Texture 出画面，不能当作首帧。
  void _onVideoFirstFrame() {
    if (!mounted || _overlayActive || _firstFrameReady) return;
    setState(() {
      _firstFrameReady = true;
      _textureFrameReady = true;
    });
    final originUrl = _activeUrl;
    final mediaId = _activeVideoId;
    if (originUrl == null || originUrl.isEmpty || mediaId == null) return;
    final key = VideoPosterCache.keyFor(
      originUrl,
      mediaId: mediaId,
      episode: _activeEp,
    );
    if (VideoPosterCache.instance.peekByKey(key) == null) {
      unawaited(_player.cacheCurrentFrameAsPoster(key));
    }
  }

  // ======================= 数据加载 =======================

  Future<void> _bootstrap() async {
    // 让出同步阶段，避免在 initState 中触发 setState / 播放副作用
    await Future<void>.value();
    if (!mounted) return;
    if (_items.isEmpty || _feed.cachedFirstPage != null) {
      await _fetchFirstPage();
    }
    await _afterFirstLoaded();
  }

  /// 首屏数据就绪后的后续动作：补加载、预取与起播（重试成功后同样复用）。
  Future<void> _afterFirstLoaded() async {
    if (!mounted || _items.isEmpty) return;
    if (_hasMore && _items.length <= 3) {
      unawaited(_loadMore());
    }
    _prefetchNextVideo();
    if (_active) {
      unawaited(_startPlaybackForCurrent());
    }
    // Tab 未激活时 `_prefetchNextVideo` 已预热当前视频非媒体数据与
    // 播放地址（不播放）；激活后再起播
  }

  Future<void> _fetchFirstPage() async {
    if (_fetchingFirst) return;
    _fetchingFirst = true;
    if (mounted) {
      setState(() {
        _loadingInitial = true;
        _loadError = null;
      });
    }
    try {
      Paged<VideoCard>? probe;
      final cached = _feed.cachedFirstPage;
      if (cached != null && cached.items.isNotEmpty) {
        probe = cached;
      } else {
        try {
          probe = await _repo.feed(1);
        } catch (_) {
          // 预取可能刚刚完成，再读一次缓存
          final again = _feed.cachedFirstPage;
          if (again != null && again.items.isNotEmpty) {
            probe = again;
          } else {
            rethrow;
          }
        }
      }
      final probePage = probe;
      final pages = probePage.pages > 0 ? probePage.pages : 1;
      // 随机选推荐页；随机页失败或为空时回退到探测页，避免首屏进入空态
      final resolved = await pickSwipeFirstPage(
        probe: probePage,
        fetchPage: _repo.feed,
      );
      if (!mounted) return;
      setState(() {
        _applyFirstPage(resolved, shuffle: true);
        _knownPages = resolved.pages > 0 ? resolved.pages : pages;
        _loadingInitial = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingInitial = false;
        _loadError = e;
      });
    } finally {
      _fetchingFirst = false;
    }
  }

  /// 首屏加载失败 / 空数据后的重试：重新拉取，成功后继续补加载、预取与起播。
  void _retryFirstPage() {
    if (_fetchingFirst) return;
    unawaited(
      _fetchFirstPage().then((_) {
        if (mounted) unawaited(_afterFirstLoaded());
      }),
    );
  }

  void _applyFirstPage(Paged<VideoCard> page, {bool shuffle = false}) {
    final seen = <String>{};
    var items = page.items.where((v) => seen.add(v.id)).toList();
    if (shuffle) {
      items = _shuffle(items);
    }
    _items
      ..clear()
      ..addAll(items);
    _currentIndex = 0;
    _textureIndex = 0;
    _textureFrameReady = false;
    _knownPages = page.pages > 0 ? page.pages : 1;
    _nextPage = (page.page > 0 ? page.page : 1) + 1;
    _hasMore = _knownPages > 1 && items.isNotEmpty;

    _loadToken++;
    _activeVideoId = null;
    _activeUrl = null;
    _pendingStartAt = null;
    _videoReady = false;
    _firstFrameReady = false;
    _resolving = false;
    _playError = null;
    _ended = false;
    _isPlaying = false;
    _lastSavedAt = null;
    if (items.isNotEmpty) {
      final p = _cache.progressOf(items.first.id);
      _activeEp = (p != null && p.ep > 0) ? p.ep : 1;
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loadingInitial || _fetchingFirst) return;
    if (_items.isEmpty) return;
    _loadingMore = true;
    if (mounted) setState(() {});
    try {
      final seen = _items.map((e) => e.id).toSet();
      var next = _nextPage;
      var fresh = <VideoCard>[];
      var tries = 0;
      var pages = _knownPages;
      while (fresh.isEmpty && tries < pages) {
        if (next > pages) next = 1;
        final page = await _repo.feed(next);
        if (!mounted) return;
        pages = page.pages > 0 ? page.pages : pages;
        _knownPages = pages;
        fresh = _shuffle(page.items.where((e) => seen.add(e.id)).toList());
        next++;
        tries++;
      }
      setState(() {
        _items.addAll(fresh);
        _nextPage = next;
        _hasMore = pages > 1 && fresh.isNotEmpty;
        _loadingMore = false;
      });
      _prefetchNextVideo();
    } catch (_) {
      // 加载下一页失败：保留 hasMore，下次滑到末尾 / 连播时重试
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  List<VideoCard> _shuffle(List<VideoCard> items) {
    final shuffled = List<VideoCard>.of(items);
    final random = Random();
    for (var i = shuffled.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final item = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = item;
    }
    return shuffled;
  }

  /// 预取当前视频（[ep] 缺省按本地续播集数）+ 后续 1~2 个视频的数据：
  /// - 非媒体（详情互动计数、评论首页、作者、播放地址、封面）始终预取；
  /// - 视频媒体（HLS 清单+前几个分片）由服务在 Wi-Fi 下写入本地代理缓存。
  /// 优先级数值越小越紧急：当前 0、后续第 1 个 1、后续第 2 个 2。
  void _prefetchNextVideo() {
    final video = _currentVideo;
    if (video != null) {
      _prefetchItem(video, ep: _activeEp, priority: 0);
    }
    _prefetchUpcoming();
  }

  /// 预取第 [ep] 集当前作品 + 当前页之后的 1~2 个视频
  void _prefetchAround(VideoCard video, int ep) {
    final count = video.episodeCount ?? 0;
    if (count <= 0 || ep + 1 <= count) {
      _prefetchItem(video, ep: ep + 1, priority: 1);
    }
    _prefetchUpcoming();
  }

  void _prefetchUpcoming({int basePriority = 1}) {
    for (var offset = 1; offset <= 2; offset++) {
      final idx = _currentIndex + offset;
      if (idx >= 0 && idx < _items.length) {
        _prefetchItem(
          _items[idx],
          priority: (basePriority + offset - 1).clamp(0, 9),
        );
      }
    }
    if (_currentIndex + 2 >= _items.length &&
        _hasMore &&
        !_loadingMore &&
        !_loadingInitial &&
        !_fetchingFirst) {
      unawaited(_loadMore());
    }
  }

  /// 目标是否仍在预取窗口内：当前作品当前集/下一集，或当前页之后 1~2 个视频。
  /// 切页后「即将成为当前」的任务继续保持有效，只有真正离开窗口的旧任务才停止，
  /// 避免刚滑到的视频其预取被切换动作中断。
  bool _prefetchStillWanted(String videoId, int ep) {
    if (!mounted) return false;
    final current = _currentVideo;
    if (current != null && current.id == videoId) {
      if (ep == _activeEp) return true;
      final nextEp = _activeEp + 1;
      final count = current.episodeCount ?? 0;
      return ep == nextEp && (count <= 0 || nextEp <= count);
    }
    for (var offset = 1; offset <= 2; offset++) {
      final idx = _currentIndex + offset;
      if (idx >= 0 && idx < _items.length && _items[idx].id == videoId) {
        return true;
      }
    }
    return false;
  }

  void _prefetchItem(VideoCard video, {int? ep, int priority = 1}) {
    final progress = _cache.progressOf(video.id);
    var targetEp =
        ep ?? ((progress != null && progress.ep > 0) ? progress.ep : 1);
    final count = video.episodeCount ?? 0;
    if (count > 0 && targetEp > count) targetEp = 1;
    if (targetEp < 1) targetEp = 1;
    unawaited(
      _mediaPrefetch.prefetchVideo(
        videoId: video.id,
        ep: targetEp,
        coverUrl: video.cover ?? video.image ?? '',
        resolveCover: _config.resolveCover,
        priority: priority,
        shouldContinue: () => _prefetchStillWanted(video.id, targetEp),
      ),
    );
  }

  /// 片尾前 5 秒触发一次：提前准备下一集/下一个视频的数据与媒体缓存。
  void _maybePrefetchNearEnd(Duration pos) {
    final dur = _player.duration;
    if (dur <= Duration.zero || pos <= Duration.zero) return;
    final remaining = dur - pos;
    if (remaining > const Duration(seconds: 5) || remaining <= Duration.zero) {
      return;
    }
    final vid = _activeVideoId;
    final video = _currentVideo;
    if (vid == null || video == null || video.id != vid) return;
    final key = '$vid:$_activeEp';
    if (!_nearEndPrefetch.add(key)) return;
    if (_nearEndPrefetch.length > 16) {
      _nearEndPrefetch.remove(_nearEndPrefetch.first);
    }
    final count = video.episodeCount ?? 0;
    final nextEp = _activeEp + 1;
    if (count <= 0 || nextEp <= count) {
      _prefetchItem(video, ep: nextEp, priority: 0);
    }
    _prefetchUpcoming();
  }

  // ======================= 播放控制 =======================

  /// 从详情接口补齐作者信息与互动状态；优先命中预取缓存，失败不影响播放。
  Future<void> _loadMeta(VideoCard video) async {
    if (_meta.containsKey(video.id)) return;
    try {
      final detail = await _feed.detailFor(video.id);
      if (!mounted) return;
      final json = detail.toJson();
      final state = json['interaction'] is Map
          ? Map<String, dynamic>.from(json['interaction'] as Map)
          : json;
      final synced = InteractionSync.instance.of(
        InteractionTarget.video,
        video.id,
      );
      _meta[video.id] = _SwipeVideoMeta(
        authorId: detail.authorId,
        authorName: detail.authorName,
        authorAvatar: detail.authorAvatar,
        liked: synced?.liked ?? _flagOf(state, const ['liked', 'is_liked']),
        collected:
            synced?.collected ?? _flagOf(state, const ['collected', 'is_collected']),
        likeCount: synced?.likeCount ?? detail.like,
        collectCount: synced?.collectCount ?? detail.collect,
        commentCount: detail.commentCount,
      );
      if (mounted && _currentVideo?.id == video.id) setState(() {});
      // 详情接口只给 author.id/name，头像需从 /api/users/{uid} 补齐
      final uid = detail.authorId;
      if (uid != null && uid > 0 && (detail.authorAvatar ?? '').isEmpty) {
        unawaited(_loadAuthorAvatar(video.id, '$uid'));
      }
    } catch (_) {
      // 作者资料加载失败时，互动栏仍使用卡片数据并展示通用头像
    }
  }

  Future<void> _loadAuthorAvatar(String videoId, String uid) async {
    try {
      final profile = await _feed.authorFor(uid);
      final avatar = profile.avatar?.trim() ?? '';
      if (!mounted || avatar.isEmpty) return;
      final meta = _meta[videoId];
      if (meta == null) return;
      meta.authorAvatar = avatar;
      if (_currentVideo?.id == videoId) setState(() {});
    } catch (_) {
      // 头像加载失败不影响作者主页入口
    }
  }

  static bool _flagOf(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final v = json[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'true';
    }
    return false;
  }

  Future<void> _openComment(VideoCard video) async {
    await showCommentSheet(context, videoId: video.id, ep: _activeEp);
  }

  Future<void> _startPlaybackForCurrent({
    int? ep,
    bool fromProgress = true,
  }) async {
    if (!mounted) return;
    final video = _currentVideo;
    if (video == null) return;
    final token = ++_loadToken;

    final progress = fromProgress ? _cache.progressOf(video.id) : null;
    var targetEp =
        ep ?? ((progress != null && progress.ep > 0) ? progress.ep : 1);
    final count = video.episodeCount ?? 0;
    if (count > 0 && targetEp > count) targetEp = 1;
    if (targetEp < 1) targetEp = 1;

    Duration? startAt;
    if (ep == null &&
        fromProgress &&
        progress != null &&
        progress.ep == targetEp &&
        progress.positionMs > 500) {
      startAt = Duration(milliseconds: progress.positionMs);
    }

    setState(() {
      _activeVideoId = video.id;
      _activeEp = targetEp;
      _activeUrl = null;
      _pendingStartAt = startAt;
      _resumeTarget = startAt;
      _resumeAppliedAt = startAt != null ? DateTime.now() : null;
      _videoReady = false;
      _firstFrameReady = false;
      _resolving = true;
      _playError = null;
      _ended = false;
      _isPlaying = false;
      _lastSavedAt = null;
    });
    unawaited(_loadMeta(video));

    try {
      await _player.pause();
      if (!mounted || token != _loadToken) return;
      final info = await _feed.playbackFor(video.id, targetEp);
      if (!mounted || token != _loadToken) return;
      if (info.url.isEmpty) {
        throw StateError('empty playback url');
      }
      _activeUrl = info.url;
      _originPosterUrls['${video.id}:$targetEp'] = info.url;
      if (_originPosterUrls.length > 60) {
        _originPosterUrls.remove(_originPosterUrls.keys.first);
      }
      // 解析出原始地址即预热 poster，避免首帧抢先到达后 VideoPoster 未及加载。
      unawaited(
        VideoPosterCache.instance.getByKey(
          VideoPosterCache.keyFor(
            info.url,
            mediaId: video.id,
            episode: targetEp,
          ),
          videoUrl: info.url,
        ),
      );
      _pendingStartAt = startAt;
      _prefetchAround(video, targetEp);

      if (!_active) {
        // 解析完成时 Tab 已不在前台：保留地址，激活后再起播
        if (mounted && token == _loadToken) {
          setState(() => _resolving = false);
        }
        return;
      }

      final playUrl = await _mediaPrefetch.playbackUrl(info.url);
      if (!mounted || token != _loadToken) return;
      await _player.setSpeed(_speedBoost ? _boostSpeed : _speed);
      if (!mounted || token != _loadToken) return;
      if (startAt != null) {
        _resumeTarget = startAt;
        _resumeAppliedAt = DateTime.now();
      }
      await _player.play(playUrl, startAt: startAt);
      if (!mounted || token != _loadToken) return;
      // 起播成功后再以续播位置落历史，避免起播前写 0 抹掉已有观看进度。
      _recordLocalHistory(video, targetEp, startAt?.inMilliseconds ?? 0);
      if (startAt != null && startAt.inMilliseconds > 0) {
        unawaited(
          _confirmResume(
            startAt,
            token,
            videoId: video.id,
            ep: targetEp,
          ),
        );
      }

      if (!_active) {
        // 起播过程中切走了 Tab：立即暂停，保留已打开的视频供恢复
        await _player.pause();
        if (!mounted || token != _loadToken) return;
        setState(() {
          _resolving = false;
          _videoReady = true;
          _pendingStartAt = null;
        });
        return;
      }

      setState(() {
        _resolving = false;
        _videoReady = true;
        _pendingStartAt = null;
        _playError = null;
      });
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _resolving = false;
        _videoReady = false;
        _playError = e;
      });
    }
  }

  /// 解析已完成但尚未起播（Tab 曾处于非激活态）时，在激活后起播
  Future<void> _playPendingUrl() async {
    final url = _activeUrl;
    if (url == null || !mounted || _resolving) return;
    final token = _loadToken;
    final startAt = _pendingStartAt;
    final videoId = _activeVideoId;
    final ep = _activeEp;
    setState(() {
      _resolving = true;
      _playError = null;
      _ended = false;
    });
    try {
      await _player.pause();
      if (!mounted || token != _loadToken) return;
      final playUrl = await _mediaPrefetch.playbackUrl(url);
      if (!mounted || token != _loadToken) return;
      await _player.setSpeed(_speedBoost ? _boostSpeed : _speed);
      if (!mounted || token != _loadToken) return;
      if (startAt != null) {
        _resumeTarget = startAt;
        _resumeAppliedAt = DateTime.now();
      }
      await _player.play(playUrl, startAt: startAt);
      if (!mounted || token != _loadToken) return;
      if (startAt != null && startAt.inMilliseconds > 0 && videoId != null) {
        unawaited(
          _confirmResume(startAt, token, videoId: videoId, ep: ep),
        );
      }
      if (!_active) {
        await _player.pause();
        if (!mounted || token != _loadToken) return;
        setState(() {
          _resolving = false;
          _videoReady = true;
          _pendingStartAt = null;
        });
        return;
      }
      setState(() {
        _resolving = false;
        _videoReady = true;
        _pendingStartAt = null;
        _playError = null;
      });
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _resolving = false;
        _videoReady = false;
        _playError = e;
      });
    }
  }

  /// 确认续播位置已落地：libmpv 在 open 刚返回时可能尚未载入媒体，
  /// 首次 seek 会被忽略；等 duration 可用后若位置仍明显偏离目标再补一次 seek。
  Future<void> _confirmResume(
    Duration target,
    int token, {
    required String videoId,
    required int ep,
  }) async {
    bool stillCurrent() =>
        mounted &&
        token == _loadToken &&
        _activeVideoId == videoId &&
        _activeEp == ep;

    Duration? duration;
    for (var i = 0; i < 30; i++) {
      final d = _player.duration;
      if (d > Duration.zero) {
        duration = d;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!stillCurrent()) return;
    }
    if (!stillCurrent()) return;
    final nearEnd =
        duration != null && target >= duration - const Duration(seconds: 2);
    final desired = nearEnd ? Duration.zero : target;
    if ((desired - _player.position).abs() <= const Duration(seconds: 2)) return;
    try {
      await _player.seek(desired).timeout(const Duration(seconds: 2));
    } catch (_) {
      // 起播初期 seek 失败时忽略，等待下一轮位置上报
    }
    if (stillCurrent()) _resumeAppliedAt = DateTime.now();
  }

  /// 续播落地前忽略播放器短暂回传的低位，避免把旧进度写回 0/起播点。
  bool _shouldIgnoreResumeDip(Duration pos) {
    final target = _resumeTarget;
    final appliedAt = _resumeAppliedAt;
    if (target == null || appliedAt == null) return false;
    if (DateTime.now().difference(appliedAt) >
        const Duration(seconds: 3)) {
      return false;
    }
    return pos < target - const Duration(seconds: 2);
  }

  void _retryCurrent() {
    if (_resolving) return;
    unawaited(_startPlaybackForCurrent(ep: _activeEp));
  }

  void _setSwipeControls(bool visible) {
    if (!mounted) return;
    if (_showControls != visible) {
      setState(() => _showControls = visible);
    }
    _syncSwipeSystemUi(controlsVisible: visible);
    if (visible) {
      _scheduleControlsAutoHide();
    } else {
      _controlsTimer?.cancel();
      _controlsTimer = null;
    }
  }

  void _scheduleControlsAutoHide() {
    _controlsTimer?.cancel();
    if (!_landscape || !_active || !_showControls || !_isPlaying) return;
    _controlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _landscape && _active && _isPlaying) {
        _setSwipeControls(false);
      }
    });
  }

  void _onBecameActive() {
    if (!mounted || _overlayActive || _items.isEmpty || _resolving) return;
    if (_landscape) _setSwipeControls(false);
    if (_ended) return;
    final video = _currentVideo;
    if (video == null) return;
    if (_activeVideoId == video.id && _activeUrl != null) {
      if (_videoReady) {
        if (_player.player.state.completed) {
          // 非激活期间当前集已播完：直接按连播逻辑处理
          unawaited(_advanceNext(completed: true));
          return;
        }
        if (!_player.isPlaying) {
          unawaited(_player.playOrPause());
        }
        unawaited(_player.setSpeed(_speedBoost ? _boostSpeed : _speed));
      } else {
        unawaited(_playPendingUrl());
      }
      return;
    }
    unawaited(_startPlaybackForCurrent());
  }

  void _onBecameInactive() {
    _clearOverlayResumeGuard();
    _persistProgress();
    if (_speedBoost) {
      _speedBoost = false;
      unawaited(_player.setSpeed(_speed));
    }
    unawaited(_player.pause());
    _controlsTimer?.cancel();
    _controlsTimer = null;
    // 切走时先收起提示，回来再重新计时
    _hintTimer?.cancel();
    _showHint = false;
  }

  void _onPageChanged(int index) {
    if (index < 0 || index >= _items.length) return;
    if (index == _currentIndex) return;

    // 保存旧页进度，停播并让旧解析失效（连播切换的进度由 _advanceNext 统一处理）
    if (!_advancingNext) {
      _persistProgress();
    }
    if (_speedBoost) {
      _speedBoost = false;
      unawaited(_player.setSpeed(_speed));
    }
    _loadToken++;
    unawaited(_player.pause());

    final video = _items[index];
    final p = _cache.progressOf(video.id);
    final count = video.episodeCount ?? 0;
    var guessEp = (p != null && p.ep > 0) ? p.ep : 1;
    if (count > 0 && guessEp > count) guessEp = 1;

    setState(() {
      _currentIndex = index;
      _activeVideoId = null;
      _activeEp = guessEp;
      _activeUrl = null;
      _pendingStartAt = null;
      _resumeTarget = null;
      _resumeAppliedAt = null;
      _videoReady = false;
      _firstFrameReady = false;
      _resolving = false;
      _playError = null;
      _ended = false;
      _isPlaying = false;
      _buffering = false;
      _lastSavedAt = null;
      _showControls = !_landscape;
    });
    _syncSwipeSystemUi(controlsVisible: _showControls);

    if (_active) {
      unawaited(_startPlaybackForCurrent());
    } else {
      _prefetchNextVideo();
    }

    if (index >= _items.length - 3) {
      unawaited(_loadMore());
    }
  }

  /// 切下一集或下一个视频。
  /// [completed] 表示由当前集自然播完触发（此时不需要保存当前集播放位置）。
  Future<void> _advanceNext({required bool completed}) async {
    if (_advancingNext || _resolving || !mounted) return;
    final video = _currentVideo;
    if (video == null) return;
    _advancingNext = true;
    try {
      final ep = _activeEp;
      final nextEp = ep + 1;
      final count = video.episodeCount ?? 0;
      final canNextEp = count <= 0 || nextEp <= count;

      // 第 1 集自然播完：交给播放器页继续自动连播，不在本页本地连播第 2 集
      if (ep == 1 && completed) {
        await _openPlayerForAutoNext(video, count);
        return;
      }

      if (!completed) {
        _persistProgress();
      }

      if (canNextEp) {
        try {
          final info = await _feed.playbackFor(video.id, nextEp);
          if (!mounted) return;
          if (info.url.isEmpty) {
            throw StateError('empty playback url');
          }
          // 进入下一集：下一集从头开始记录
          unawaited(_cache.saveProgress(video.id, nextEp, 0));
          _recordLocalHistory(video, nextEp, 0);
          await _startPlaybackForCurrent(ep: nextEp, fromProgress: false);
          return;
        } catch (_) {
          // 下一集解析失败 → 落到下一个视频
        }
      }
      if (!mounted) return;
      // 即将切走：当前集进度归零，避免重入时一开播就触发完结
      unawaited(_cache.saveProgress(video.id, ep, 0));
      _recordLocalHistory(video, ep, 0);
      await _goNextVideo();
    } finally {
      _advancingNext = false;
    }
  }

  /// 当前视频第 1 集播完 → 跳转播放器页并开启自动连播。
  /// 跳转期间暂停并屏蔽本页的全局 PlayerService 事件，返回后恢复当前视频播放。
  Future<void> _openPlayerForAutoNext(VideoCard video, int count) =>
      _openOverlayRoute(() async {
        final nextEp = count == 1 ? 1 : 2;
        // 先把作品「最近一集」索引推进到下一集，再进入播放器：播放页首次加载
        // 允许按保存集数纠正，若索引仍停在第 1 集会被纠正回第 1 集重播而不是
        // 续播下一集。已有下一集历史进度时合并保留，由播放页继续续播。
        await _cache.saveProgress(video.id, nextEp, 0);
        _loadToken++;
        _activeVideoId = null;
        _activeUrl = null;
        _pendingStartAt = null;
        _resumeTarget = null;
        _resumeAppliedAt = null;
        _videoReady = false;
        _firstFrameReady = false;
        _resolving = false;
        _ended = false;
        _isPlaying = false;
        _lastSavedAt = null;
        if (mounted) setState(() {});
        await _player.pause();
        if (!context.mounted) return;
        await context.router.push(PlayerRoute(id: video.id, ep: nextEp));
      });

  Future<void> _goNextVideo() async {
    if (!mounted) return;
    if (_currentIndex + 1 >= _items.length) {
      if (_hasMore && !_loadingMore) {
        await _loadMore();
      }
    }
    if (!mounted) return;
    if (_currentIndex + 1 < _items.length) {
      if (_pageController.hasClients) {
        await _pageController.nextPage(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      } else {
        _onPageChanged(_currentIndex + 1);
      }
      return;
    }
    // 已是最后一个视频且没有更多数据：停在末尾并展示“重播”
    if (mounted) {
      setState(() {
        _ended = true;
        _isPlaying = false;
      });
    }
  }

  void _replay() {
    final video = _currentVideo;
    if (video == null || _resolving) return;
    unawaited(_cache.saveProgress(video.id, 1, 0));
    _recordLocalHistory(video, 1, 0, resetPosition: true);
    unawaited(_startPlaybackForCurrent(ep: 1, fromProgress: false));
  }

  void _playNextEpisode() {
    if (_items.isEmpty) return;
    unawaited(_advanceNext(completed: false));
  }

  // ======================= 播放器事件 =======================

  void _onCompleted(bool completed) {
    if (!completed) return;
    if (!mounted || !_active || _overlayActive) return;
    if (_resolving || !_videoReady || _ended) return;
    // 播放完成即写入「已看完」，先于自动连播切到下一集
    final video = _currentVideo;
    if (video != null && video.id == _activeVideoId) {
      _recordLocalHistory(
        video,
        _activeEp,
        _player.position.inMilliseconds,
        finished: true,
      );
    }
    if (!GetIt.I<TokenStore>().autoPlayNext) {
      setState(() {
        _ended = true;
        _isPlaying = false;
      });
      return;
    }
    unawaited(_advanceNext(completed: true));
  }

  void _onPlayingChanged(bool playing) {
    if (_overlayActive) return;
    final wasPlaying = _isPlaying;
    if (wasPlaying == playing) return;
    _isPlaying = playing;
    // 上层 PlayerPage.dispose 的延迟 pause 落到这里时，立即再恢复一次播放，
    // 并跳过把这次 pause 当作本页手动暂停去落盘进度。
    if (!playing &&
        _resumeAfterOverlayPop &&
        mounted &&
        _active &&
        _videoReady &&
        !_resolving &&
        !_ended) {
      _clearOverlayResumeGuard();
      _onBecameActive();
      return;
    }
    if (wasPlaying &&
        !playing &&
        mounted &&
        _active &&
        _videoReady &&
        !_resolving &&
        !_ended &&
        !_advancingNext) {
      _persistProgress();
    }
    if (mounted) setState(() {});
    if (playing) {
      _scheduleControlsAutoHide();
    } else if (_landscape && _active) {
      _setSwipeControls(true);
    }
  }

  void _onPositionTick(Duration pos) {
    if (!mounted ||
        !_active ||
        _overlayActive ||
        !_videoReady ||
        _resolving ||
        _ended) {
      return;
    }
    if (!_player.isPlaying) return;
    if (_shouldIgnoreResumeDip(pos)) return;
    final vid = _activeVideoId;
    if (vid == null) return;
    // 片尾前 5 秒触发一次后续数据/媒体预加载（不受进度保存节流影响）
    _maybePrefetchNearEnd(pos);
    final now = DateTime.now();
    if (_lastSavedAt != null &&
        now.difference(_lastSavedAt!) < const Duration(seconds: 2)) {
      return;
    }
    final dur = _player.duration;
    if (dur > Duration.zero && pos >= dur - const Duration(milliseconds: 500)) {
      // 即将播完，交给 completed 逻辑统一处理
      return;
    }
    if (pos <= Duration.zero) return;
    _lastSavedAt = now;
    unawaited(_cache.saveProgress(vid, _activeEp, pos.inMilliseconds));
    final video = _currentVideo;
    if (video != null && video.id == vid) {
      _recordLocalHistory(
        video,
        _activeEp,
        pos.inMilliseconds,
        finished: false,
      );
    }
  }

  void _persistProgress() {
    unawaited(_persistProgressAsync());
  }

  Future<void> _persistProgressAsync() async {
    final vid = _activeVideoId;
    if (vid == null || !_videoReady || _ended || _resolving) return;
    final pos = _player.position;
    if (pos <= Duration.zero) return;
    if (_shouldIgnoreResumeDip(pos)) return;
    final dur = _player.duration;
    if (dur > Duration.zero && pos >= dur - const Duration(milliseconds: 500)) {
      // 已到结尾：由 completed 连播逻辑接管，避免把“下一集/已切走”的进度覆盖成结尾
      return;
    }
    var ms = pos.inMilliseconds;
    if (dur > Duration.zero && ms > dur.inMilliseconds) {
      ms = dur.inMilliseconds;
    }
    if (ms <= 0) return;
    await _cache.saveProgress(vid, _activeEp, ms);
    final video = _currentVideo;
    if (video != null && video.id == vid) {
      _recordLocalHistory(video, _activeEp, ms, finished: false);
    }
  }

  /// 观看历史写入本地 SQLite（fire-and-forget，绝不阻塞播放）
  void _recordLocalHistory(
    VideoCard video,
    int ep,
    int positionMs, {
    bool? finished,
    bool resetPosition = false,
  }) {
    final meta = _meta[video.id];
    unawaited(() async {
      try {
        await GetIt.I<LocalLibraryRepository>().recordHistory(
          videoId: video.id,
          ep: ep < 1 ? 1 : ep,
          positionMs: positionMs,
          title: video.title,
          cover: video.cover ?? video.image,
          score: video.score,
          episodeCount: video.episodeCount,
          categoryName: video.cateId,
          authorId: meta?.authorId ?? video.authorId,
          authorName: meta?.authorName ?? video.authorName,
          authorAvatar: meta?.authorAvatar ?? video.authorAvatar,
          tags: video.tags,
          finished: finished,
          resetPosition: resetPosition,
        );
      } catch (_) {}
    }());
  }

  void _onSeek(Duration target) {
    if (!_videoReady || _activeUrl == null || _resolving) return;
    final dur = _player.duration;
    var t = target;
    if (t < Duration.zero) t = Duration.zero;
    if (dur > Duration.zero && t > dur) t = dur;
    if (_ended) {
      setState(() => _ended = false);
      unawaited(_replayFrom(t));
    } else {
      unawaited(_player.seek(t));
    }
  }

  /// 播完后拖动进度条重播：同样经由媒体缓存代理取流，命中已预加载的分片。
  Future<void> _replayFrom(Duration startAt) async {
    final url = _activeUrl;
    if (url == null) return;
    final token = _loadToken;
    final playUrl = await _mediaPrefetch.playbackUrl(url);
    if (!mounted || token != _loadToken) return;
    await _player.play(playUrl, startAt: startAt);
    if (!mounted || token != _loadToken) return;
    await _player.setSpeed(_speedBoost ? _boostSpeed : _speed);
  }

  // ======================= 手势 =======================

  void _handleTap() {
    if (!_active) return;
    unawaited(HapticFeedback.selectionClick());
    // 横屏沉浸时第一次点击只唤出 controls 与状态栏，避免误触进入播放页。
    if (_landscape && !_showControls) {
      _setSwipeControls(true);
      return;
    }
    _scheduleControlsAutoHide();
    final video = _currentVideo;
    if (video == null) return;
    unawaited(_openPlayer(video));
  }

  void _handleDoubleTap() {
    if (!_active) return;
    unawaited(HapticFeedback.mediumImpact());
    if (_ended) {
      _replay();
      return;
    }
    _togglePlayPause();
  }

  void _togglePlayPause() {
    if (!_active || !_videoReady || _activeUrl == null) return;
    if (_ended || _resolving) return;
    _clearOverlayResumeGuard();
    if (_player.isPlaying) {
      _persistProgress();
    }
    unawaited(_player.playOrPause());
  }

  void _beginSpeedBoost() {
    if (!_active || !_videoReady || _resolving || _ended) return;
    if (_speedBoost) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _speedBoost = true);
    unawaited(_player.setSpeed(_boostSpeed));
  }

  void _endSpeedBoost() {
    if (!_speedBoost) return;
    unawaited(HapticFeedback.lightImpact());
    if (mounted) {
      setState(() => _speedBoost = false);
    } else {
      _speedBoost = false;
    }
    unawaited(_player.setSpeed(_speed));
  }

  Future<void> _openDetail(VideoCard video) =>
      _openOverlayRoute(() async {
        _persistProgress();
        unawaited(_player.pause());
        if (!context.mounted) return;
        await context.router.pushPath('/detail/${video.id}');
      });

  void _maybeShowHint() {
    if (_hintDone) return;
    _hintTimer?.cancel();
    _showHint = true;
    _hintTimer = Timer(const Duration(seconds: 3), () {
      _hintDone = true;
      if (mounted && _showHint) {
        setState(() => _showHint = false);
      }
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollEndNotification &&
        _textureIndex != _currentIndex) {
      setState(() {
        _textureIndex = _currentIndex;
        _textureFrameReady = _firstFrameReady;
      });
    }
    if (notification is OverscrollNotification &&
        notification.overscroll > 0 &&
        _items.isNotEmpty &&
        _currentIndex >= _items.length - 1 &&
        !_hasMore) {
      _showNoMoreToast();
    }
    return false;
  }

  void _showNoMoreToast() {
    if (!mounted) return;
    _noMoreTimer?.cancel();
    if (!_showNoMoreHint) {
      setState(() => _showNoMoreHint = true);
    }
    _noMoreTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && _showNoMoreHint) {
        setState(() => _showNoMoreHint = false);
      }
    });
  }

  @override
  void dispose() {
    _nearEndPrefetch.clear();
    if (_subscribedRoute != null) {
      AppRouter.routeObserver.unsubscribe(this);
      _subscribedRoute = null;
    }
    _tabsRouter?.removeListener(_onTabsChanged);
    _hintTimer?.cancel();
    _controlsTimer?.cancel();
    _noMoreTimer?.cancel();
    _clearOverlayResumeGuard();
    _persistProgress();
    _completedSub?.cancel();
    _playingSub?.cancel();
    _positionSub?.cancel();
    _bufferingSub?.cancel();
    _interactionSub?.cancel();
    unawaited(_player.pause());
    unawaited(_player.setSpeed(_defaultSpeed));
    _pageController.dispose();
    super.dispose();
  }

  // ======================= 构建 =======================

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    Widget body;
    if (_items.isEmpty) {
      if (_loadingInitial || _fetchingFirst) {
        body = const LoadingView();
      } else if (_loadError != null) {
        body = ErrorView(
          message: t.common.error,
          onRetry: _retryFirstPage,
        );
      } else {
        // 空数据同样保留重试入口，避免一次抖动后停在「暂无数据」无法恢复
        body = EmptyView(onRetry: _retryFirstPage);
      }
    } else {
      body = _buildFeed(context, t);
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: body),
    );
  }

  /// 同步任意页面（播放页/详情页/本页）产生的点赞收藏变化到会话内元信息，
  /// 避免滑走重建或从播放器返回后图标与计数回退。
  void _onInteractionSync(InteractionEvent event) {
    if (!mounted || event.target != InteractionTarget.video) return;
    final videoId = event.videoId;
    final s = event.snapshot;
    final meta = _meta[videoId];
    if (meta != null) {
      final changed = meta.liked != s.liked ||
          meta.collected != s.collected ||
          meta.likeCount != s.likeCount ||
          meta.collectCount != s.collectCount;
      if (!changed) return;
      meta.liked = s.liked;
      meta.collected = s.collected;
      meta.likeCount = s.likeCount;
      meta.collectCount = s.collectCount;
      if (_currentVideo?.id == videoId) setState(() {});
    }
  }

  /// 刷短剧页右侧竖向互动栏，与画面同位移，切视频时同步上下滑动。
  Widget _buildInteractionOverlay(VideoCard video) {
    final meta = _meta[video.id];
    return Positioned(
      left: 0,
      right: 14,
      top: 0,
      bottom: 140,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 64),
          child: IgnorePointer(
            ignoring: !_showControls && _landscape,
            child: InteractionBar(
              key: ValueKey('swipe-${video.id}'),
              videoId: video.id,
              ep: _activeEp,
              initialLiked: meta?.liked ?? false,
              initialCollected: meta?.collected ?? false,
              likeCount: meta?.likeCount ?? video.likes,
              collectCount: meta?.collectCount ?? video.favorites,
              commentCount: meta?.commentCount ?? video.comments,
              authorId: meta?.authorId ?? video.authorId,
              authorName: meta?.authorName ?? video.authorName,
              authorAvatar: meta?.authorAvatar ?? video.authorAvatar,
              title: video.title,
              cover: video.cover ?? video.image,
              score: video.score,
              episodeCount: video.episodeCount,
              categoryName: video.cateId,
              tags: video.tags,
              dark: true,
              compact: true,
              vertical: true,
              showRating: false,
              onAction: _scheduleControlsAutoHide,
              onCommentTap: () => unawaited(_openComment(video)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeed(BuildContext context, Translations t) {
    final exitSwipe = ShellTabsScope.maybeOf(context)?.onExitSwipe;
    return Stack(
      fit: StackFit.expand,
      children: [
        // 视频播放画面、控制层与封面均绑定在每一个列表项内，随 PageView 滑动
        // 按需创建/释放；切页时旧项卸载视频纹理，新项按自身首帧状态撤封面。
        NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            onPageChanged: _onPageChanged,
            itemCount: _items.length,
            itemBuilder: (context, index) =>
                _buildPageItem(context, index, t, exitSwipe),
          ),
        ),

        // 首次进入提示：上下滑动切换
        if (_showHint)
          Positioned(
            left: 0,
            right: 0,
            top: 52,
            child: IgnorePointer(
              child: Center(
                child: _OverlayGlass(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        t.feed.hint,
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

        // 到底提示：没有更多了
        if (_showNoMoreHint)
          Positioned(
            left: 0,
            right: 0,
            top: 52,
            child: IgnorePointer(
              child: Center(
                child: _OverlayGlass(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Text(
                    t.feed.noMore,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),

        // 长按倍速提示
        if (_speedBoost)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: _OverlayGlass(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.fast_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${t.feed.longPressSpeed} ${_boostSpeed.toStringAsFixed(1)}x',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPageItem(
    BuildContext context,
    int index,
    Translations t,
    void Function()? exitSwipe,
  ) {
    final video = _items[index];
    final isCurrent = index == _currentIndex;
    final isTextureItem = index == _textureIndex;
    final posterEp = video.id == _activeVideoId
        ? _activeEp
        : (_cache.progressOf(video.id)?.ep ?? 1);
    final originUrl = _originPosterUrls['${video.id}:$posterEp'] ?? '';
    // 持有视频纹理的 item 真实首帧可见后移除 poster；滑动过渡期间旧 item
    // 仍持有纹理不会中途闪回封面，新 item 保留 poster 直到滑动结束与首帧就绪。
    final showCover = !isTextureItem || !_textureFrameReady;
    final count = video.episodeCount ?? 0;
    final epText = count > 0 ? '第 $_activeEp 集 / 共 $count 集' : '第 $_activeEp 集';

    return GestureDetector(
      key: ValueKey('swipe_item_${video.id}'),
      behavior: HitTestBehavior.translucent,
      onTap: isCurrent ? _handleTap : null,
      onDoubleTap: isCurrent ? _handleDoubleTap : null,
      onLongPressStart: isCurrent ? (_) => _beginSpeedBoost() : null,
      onLongPressEnd: isCurrent ? (_) => _endSpeedBoost() : null,
      onLongPressCancel: isCurrent ? _endSpeedBoost : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 视频自带 poster / 关键帧：页面自身最底层并裁切在本页范围内；
          // 仅当前纹理项主动获取，离屏项只显示已有内存缓存，无可用 poster 时纯黑，
          // 不回退到剧集封面。当前视频出画后移除，只保留纯黑底色衬底。
          ClipRect(
            child: showCover
                ? VideoPoster(
                    videoUrl: originUrl,
                    mediaId: video.id,
                    episode: posterEp,
                    fit: BoxFit.cover,
                    enabled: isTextureItem && !_firstFrameReady,
                  )
                : const ColoredBox(color: Colors.black),
          ),
          // 顶部轻微压暗，提升左上角信息可读性
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0x00000000)],
                  stops: [0.0, 0.2],
                ),
              ),
            ),
          ),
          // 视频播放画面与当前项动态绑定：随 PageView 项的创建/销毁挂载，
          // 不再由全局浮层手动位移，切页时各项封面/首帧状态互不干扰。
          if (isTextureItem)
            IgnorePointer(
              child: HgVideoView(
                service: _player,
                fit: BoxFit.contain,
                mediaKey: _textureIndex,
                onFirstFrame: _onVideoFirstFrame,
              ),
            ),
          // 解析/首帧进行中；解析失败时改由下方重试层接管，避免一直转圈
          if (isCurrent &&
              (_resolving || (!_firstFrameReady && _playError == null)))
            const IgnorePointer(
              child: Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                  ),
                ),
              ),
            ),
          // 首帧之后的播放中缓冲：只展示轻量指示器，控制层保持可用
          if (isCurrent && _controlsReady && _buffering)
            const IgnorePointer(
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                  ),
                ),
              ),
            ),
          // 左上角：返回（退出全屏）+ 集数 badge，绑定在当前项
          if (isCurrent && (exitSwipe != null || _controlsReady))
            Positioned(
              left: 12,
              top: 12,
              child: AnimatedOpacity(
                opacity: _showControls ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (exitSwipe != null) ...[
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: exitSwipe,
                          child: const _OverlayGlass(
                            padding: EdgeInsets.all(7),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (_controlsReady)
                        IgnorePointer(
                          child: _OverlayGlass(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.movie_filter_outlined,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  epText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          // 播放器控制层：仅当前项首帧就绪后按需创建
          if (isCurrent && _controlsReady) ...[
            _buildInteractionOverlay(video),
            if (!_isPlaying && !_ended && !_speedBoost)
              Positioned.fill(
                child: Center(
                  child: _overlayTap(
                    onTap: _togglePlayPause,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0x66000000),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                ),
              ),
            if (_ended)
              Positioned.fill(
                child: Center(
                  child: _overlayTap(
                    onTap: _replay,
                    child: _OverlayGlass(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      radius: 28,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.replay_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          SizedBox(width: 6),
                          Text(
                            '重播',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: _showControls ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: _buildBottomPanel(context, t),
                ),
              ),
            ),
          ],
          // 播放地址解析/起播失败：不依赖首帧就绪即可重试
          if (isCurrent && _playError != null && !_resolving && !_ended)
            Positioned.fill(
              child: Center(
                child: _overlayTap(
                  onTap: _retryCurrent,
                  child: _OverlayGlass(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.refresh_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.common.retry,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context, Translations t) {
    final video = _currentVideo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_showControls && video != null) _buildInfoPanel(context, t, video),
        DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x73000000)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
            child: SwipeProgressBar(
              positionStream: _player.positionStream,
              durationStream: _player.durationStream,
              initialPosition: _player.position,
              initialDuration: _player.duration,
              enabled: _controlsReady,
              onSeek: _onSeek,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoPanel(
    BuildContext context,
    Translations t,
    VideoCard video,
  ) {
    final count = video.episodeCount ?? 0;
    final epText = count > 0 ? '第 $_activeEp 集 / 共 $count 集' : '第 $_activeEp 集';
    final tags = video.tags ?? const <String>[];
    final score = video.score ?? 0;
    final likes = _meta[video.id]?.likeCount ?? video.likes ?? 0;
    final canNext = _controlsReady;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 4),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xB3000000)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行：点击进入详情页
          _overlayTap(
            onTap: () {
              unawaited(_openDetail(video));
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    video.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
                if (score > 0) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                  const SizedBox(width: 2),
                  Text(
                    score.toStringAsFixed(1),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Flexible(
                child: IgnorePointer(
                  child: Text(
                    epText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: IgnorePointer(
                    child: Text(
                      tags.take(2).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _actionChip(
                icon: Icons.skip_next_rounded,
                label: t.feed.nextEpisode,
                onTap: canNext ? _playNextEpisode : null,
              ),
              const SizedBox(width: 8),
              _actionChip(
                icon: Icons.info_outline_rounded,
                label: '详情',
                onTap: () {
                  unawaited(_openDetail(video));
                },
              ),
              const Spacer(),
              // 点赞仅作展示
              IgnorePointer(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    if (likes > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        _fmtCount(likes),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 覆盖在 PageView 之上的可点击元素：
  /// 自身 translucent 注册命中但不拦截事件，内部视觉套 IgnorePointer，
  /// 这样点击可正常响应、以拖动开始的竖向滑页也不会被挡住。
  Widget _overlayTap({VoidCallback? onTap, required Widget child}) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: IgnorePointer(child: child),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return _overlayTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x3DFFFFFF), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtCount(int n) {
    if (n >= 100000000) return '${(n / 100000000).toStringAsFixed(1)}亿';
    if (n >= 10000) return '${(n / 10000).toStringAsFixed(1)}w';
    return '$n';
  }
}

/// 半透明玻璃胶囊底（覆盖层信息）
class _OverlayGlass extends StatelessWidget {
  const _OverlayGlass({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.radius = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0x80000000),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x33FFFFFF), width: 0.8),
      ),
      child: child,
    );
  }
}

/// 刷短剧页由详情接口补齐的作者与互动状态。
class _SwipeVideoMeta {
  _SwipeVideoMeta({
    this.authorId,
    this.authorName,
    this.authorAvatar,
    required this.liked,
    required this.collected,
    this.likeCount,
    this.collectCount,
    this.commentCount,
  });

  final int? authorId;
  final String? authorName;
  String? authorAvatar;
  bool liked;
  bool collected;
  int? likeCount;
  int? collectCount;
  final int? commentCount;
}

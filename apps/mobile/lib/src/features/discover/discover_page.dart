import 'package:auto_route/auto_route.dart';
import 'package:hg_mobile/src/widgets/hg_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';
import 'paged_video_grid.dart';

/// 单次横向拖拽手势的共享状态（physics 会在 rebuild 时经 applyTo 重建实例，
/// 因此把手势状态放在独立对象里，避免重建打断限制）。
class GesturePageLimit {
  double? dragStartPixels;
  bool movedHorizontally = false;

  /// 新手势开始时重置；手势内发生横向分页位移时记录，用于阻止
  /// 「滑到边界的同一手势立刻触发外层 Tab 切换」。
  void onNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      dragStartPixels = null;
      movedHorizontally = false;
    } else if (notification is ScrollUpdateNotification &&
        notification.metrics.axis == Axis.horizontal &&
        (notification.scrollDelta ?? 0).abs() > 1) {
      movedHorizontally = true;
    }
  }

  /// 只有在新手势直接于边界过滚动时，才允许切换外层 Tab。
  bool get canSwitchOuterTab => !movedHorizontally;
}

/// 限制单次拖拽手势最多滑动一个视口宽度，规避快速滑动时
/// 外层发现页签（专题→榜单→分类）或内层榜单页签（潜力榜→热播榜）被一次手势跳过。
class SinglePagePerGesturePhysics extends ScrollPhysics {
  SinglePagePerGesturePhysics({
    super.parent,
    required this.limit,
  });

  final GesturePageLimit limit;

  @override
  SinglePagePerGesturePhysics applyTo(ScrollPhysics? ancestor) {
    return SinglePagePerGesturePhysics(
      parent: buildParent(ancestor),
      limit: limit,
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final start = limit.dragStartPixels ??= position.pixels;
    final viewport = position.viewportDimension;
    if (viewport <= 0) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    final target = (position.pixels - offset)
        .clamp(start - viewport, start + viewport)
        .toDouble();
    return super.applyPhysicsToUserOffset(position, position.pixels - target);
  }
}

/// 从过滚动通知中取实时页码，避免使用可能滞后的 Tab 状态做边界判断。
int? _horizontalPageOf(ScrollMetrics metrics) {
  if (metrics is! PageMetrics) return null;
  return metrics.page?.round();
}

/// 发现：分类 / 榜单 / 专题 / 图文 四个页签（主壳嵌套 Tab 路由 `DiscoverRoute`）
@RoutePage()
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  late final _physics = SinglePagePerGesturePhysics(
    parent: const ClampingScrollPhysics(),
    limit: GesturePageLimit(),
  );

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return AutoTabsRouter.tabBar(
      physics: _physics,
      routes: const [
        DiscoverCategoriesRoute(),
        DiscoverRanksRoute(),
        DiscoverTopicsRoute(),
        DiscoverPostsRoute(),
      ],
      builder: (context, child, tabController) {
        final tabs = AutoTabsRouter.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(t.nav.discover),
            actions: [
              IconButton(
                tooltip: t.search.hint,
                icon: const HgIcon(HgIcons.search, size: 23),
                onPressed: () => context.router.pushPath('/search'),
              ),
              PopupMenuButton<String>(
                tooltip: '更多内容',
                onSelected: (path) => context.router.pushPath(path),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: '/sort-videos',
                    child: Text('排序筛选'),
                  ),
                  PopupMenuItem(
                    value: '/long-videos',
                    child: Text('长视频'),
                  ),
                  PopupMenuItem(
                    value: '/feed-today',
                    child: Text('今日推荐'),
                  ),
                ],
              ),
              IconButton(
                tooltip: t.discover.messages,
                icon: const Icon(Icons.notifications_none),
                onPressed: () => context.router.pushPath('/messages'),
              ),
            ],
            bottom: TabBar(
              controller: tabController,
              onTap: tabs.setActiveIndex,
              tabs: [
                Tab(text: t.discover.categories),
                Tab(text: t.discover.ranks),
                Tab(text: t.discover.topics),
                Tab(text: t.discover.posts),
              ],
            ),
          ),
          body: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              _physics.limit.onNotification(notification);
              return false;
            },
            child: child,
          ),
        );
      },
    );
  }
}

/// 分类页签：横向分类 Chips + 作品网格（分页）
@RoutePage()
class DiscoverCategoriesPage extends StatefulWidget {
  const DiscoverCategoriesPage({super.key});

  @override
  State<DiscoverCategoriesPage> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<DiscoverCategoriesPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  /// 分类列表就绪后才创建，可直接以目标分类为初始页，避免首帧先请求
  /// 排在前面的已下线分类（如 ai-mogai 返回 410）。
  PageController? _pageController;
  late final _physics = SinglePagePerGesturePhysics(
    parent: const ClampingScrollPhysics(),
    limit: GesturePageLimit(),
  );
  List<CategoryItem> _categories = const [];
  int _selected = 0;
  bool _loading = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // 站点配置会保留下架分类（接口 410），这里先过滤，只展示仍有内容的分类
      final list = await _repo.availableCategories();
      if (!mounted || gen != _generation) return;
      // 默认优先选「短剧」分类（内容最全），避免落到空的分类
      final preferred = list.indexWhere((c) => c.route == 'ai-duanju');
      final selected = preferred >= 0 ? preferred : 0;
      _pageController ??= PageController(initialPage: selected);
      final controller = _pageController!;
      setState(() {
        _categories = list;
        _selected = selected;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            controller.hasClients &&
            controller.page?.round() != _selected) {
          controller.jumpToPage(_selected);
        }
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _selectCategory(int index) {
    final controller = _pageController;
    if (controller == null ||
        index == _selected ||
        !controller.hasClients) {
      return;
    }
    controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  bool _onScrollNotification(ScrollNotification notification) {
    _physics.limit.onNotification(notification);
    if (notification is! OverscrollNotification ||
        notification.metrics.axis != Axis.horizontal ||
        notification.overscroll == 0 ||
        !_physics.limit.canSwitchOuterTab) {
      return false;
    }
    final tabs = AutoTabsRouter.of(context);
    if (tabs.activeIndex != 0) return false;
    final current = _horizontalPageOf(notification.metrics);
    if (current == null) return false;
    if (current == _categories.length - 1 && notification.overscroll > 0) {
      tabs.setActiveIndex(1);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _categories.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _categories.isEmpty) {
      return ErrorView(message: _error, onRetry: _load);
    }
    if (_categories.isEmpty) {
      return const EmptyView();
    }
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final cate = _categories[i];
              return FilterPill(
                label: cate.name,
                selected: i == _selected,
                onTap: () => _selectCategory(i),
              );
            },
          ),
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: PageView.builder(
              controller: _pageController!,
              physics: _physics,
              onPageChanged: (index) {
                if (_selected == index) return;
                setState(() => _selected = index);
              },
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return PagedVideoGrid(
                  key: ValueKey(category.route),
                  fetchPage: (page) =>
                      _repo.categoryVideos(category.route, page),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// 榜单页签：hot / recommend / potential 切换 + 虚拟列表
@RoutePage()
class DiscoverRanksPage extends StatefulWidget {
  const DiscoverRanksPage({super.key});

  @override
  State<DiscoverRanksPage> createState() => _RanksTabState();
}

class _RanksTabState extends State<DiscoverRanksPage> {
  static const _types = ['hot', 'recommend', 'potential'];
  final _pageController = PageController();
  late final _physics = SinglePagePerGesturePhysics(
    parent: const ClampingScrollPhysics(),
    limit: GesturePageLimit(),
  );
  String _type = 'hot';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _select(String type) {
    final index = _types.indexOf(type);
    if (index < 0 || index == _types.indexOf(_type)) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  bool _onScrollNotification(ScrollNotification notification) {
    _physics.limit.onNotification(notification);
    if (notification is! OverscrollNotification ||
        notification.metrics.axis != Axis.horizontal ||
        notification.overscroll == 0 ||
        !_physics.limit.canSwitchOuterTab) {
      return false;
    }
    final tabs = AutoTabsRouter.of(context);
    if (tabs.activeIndex != 1) return false;
    final current = _horizontalPageOf(notification.metrics);
    if (current == null) return false;
    if (current == 0 && notification.overscroll < 0) {
      tabs.setActiveIndex(0);
    } else if (current == _types.length - 1 && notification.overscroll > 0) {
      tabs.setActiveIndex(2);
    }
    return false;
  }

  String _labelOf(Translations t, String type) {
    switch (type) {
      case 'recommend':
        return t.rank.recommend;
      case 'potential':
        return t.rank.potential;
      default:
        return t.rank.hot;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: _types.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final type = _types[i];
              return FilterPill(
                label: _labelOf(t, type),
                selected: _type == type,
                onTap: () => _select(type),
              );
            },
          ),
        ),
        Expanded(child: _buildBody(config)),
      ],
    );
  }

  Widget _buildBody(HgRuntimeConfig config) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: PageView.builder(
        controller: _pageController,
        physics: _physics,
        onPageChanged: (index) {
          if (_type == _types[index]) return;
          setState(() => _type = _types[index]);
        },
        itemCount: _types.length,
        itemBuilder: (context, index) =>
            _RankTypePage(type: _types[index], config: config),
      ),
    );
  }
}

class _RankTypePage extends StatefulWidget {
  const _RankTypePage({required this.type, required this.config});

  final String type;
  final HgRuntimeConfig config;

  @override
  State<_RankTypePage> createState() => _RankTypePageState();
}

class _RankTypePageState extends State<_RankTypePage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  List<RankItem> _items = const [];
  bool _loading = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.ranks(widget.type);
      if (!mounted || gen != _generation) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _load);
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [SizedBox(height: 280, child: EmptyView())],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final item = _items[i];
          return _RankTile(
            item: item,
            config: widget.config,
            onTap: () => context.router.pushPath('/detail/${item.videoId}'),
          );
        },
      ),
    );
  }
}

String _formatMetric(num value) {
  if (value >= 100000000) {
    return '${(value / 100000000).toStringAsFixed(1)}亿';
  }
  if (value >= 10000) {
    return '${(value / 10000).toStringAsFixed(1)}万';
  }
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}

class _RankTile extends StatelessWidget {
  const _RankTile({
    required this.item,
    required this.config,
    required this.onTap,
  });

  final RankItem item;
  final HgRuntimeConfig config;
  final VoidCallback onTap;

  Color _rankColor() {
    switch (item.rank) {
      case 1:
        return const Color(0xFFE53935);
      case 2:
        return const Color(0xFFFB8C00);
      case 3:
        return const Color(0xFFF9A825);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final top = item.rank <= 3;
    final cover = config.resolveCover(item.cover ?? '');
    final title = item.title.trim().isEmpty ? item.videoId : item.title.trim();
    final score = item.score ?? 0;
    final episodes = item.episodeCount ?? 0;
    final metricLabel = item.metricLabel ?? '';
    final metricValue = item.metricValue;
    final showMetric = metricLabel.isNotEmpty && metricValue != null;
    final cateName = (item.cateName ?? '').trim();
    final rankColor = _rankColor();

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: top
                  ? Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: rankColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${item.rank}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        '${item.rank}',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 58,
                height: 78,
                child: CoverImage(url: cover),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (cateName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      cateName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (score > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              size: 12,
                              color: Colors.amber.shade700,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              score.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      if (episodes > 0)
                        Text(
                          item.isFinished == true
                              ? '$episodes集 · ${t.detail.finished}'
                              : '$episodes集 · ${t.detail.ongoing}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      if (showMetric)
                        Text(
                          '$metricLabel ${_formatMetric(metricValue)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 专题页签：专题列表（虚拟列表）
@RoutePage()
class DiscoverTopicsPage extends StatefulWidget {
  const DiscoverTopicsPage({super.key});

  @override
  State<DiscoverTopicsPage> createState() => _TopicsTabState();
}

class _TopicsTabState extends State<DiscoverTopicsPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  List<TopicItem> _items = const [];
  bool _loading = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.topics();
      if (!mounted || gen != _generation) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = GetIt.I<HgRuntimeConfig>();
    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _load);
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [SizedBox(height: 280, child: EmptyView())],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final topic = _items[i];
          return _TopicTile(
            topic: topic,
            config: config,
            onTap: () {
              final slug = (topic.slug ?? '').trim();
              final key = slug.isEmpty ? topic.id : slug;
              context.router.pushPath('/topic/$key');
            },
          );
        },
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.topic,
    required this.config,
    required this.onTap,
  });

  final TopicItem topic;
  final HgRuntimeConfig config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cover = config.resolveCover(topic.cover ?? '');
    final title = topic.title.trim().isEmpty ? topic.id : topic.title.trim();
    final intro = (topic.intro ?? '').trim();
    final count = topic.videoCount ?? 0;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CoverImage(url: cover),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            if (intro.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                intro,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              '$count 部作品',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}

/// 图文页签：分页 + 虚拟列表
@RoutePage()
class DiscoverPostsPage extends StatefulWidget {
  const DiscoverPostsPage({super.key});

  @override
  State<DiscoverPostsPage> createState() => _PostsTabState();
}

class _PostsTabState extends State<DiscoverPostsPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  final _scroll = ScrollController();
  final _items = <PostCard>[];
  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _refreshing = false;
  bool _moreError = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Future<void> _loadFirst({bool fromRefresh = false}) async {
    final gen = ++_generation;
    setState(() {
      if (!fromRefresh) _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
    });
    try {
      final res = await _repo.posts(1);
      if (!mounted || gen != _generation) return;
      final ids = <String>{};
      setState(() {
        _items
          ..clear()
          ..addAll(res.items.where((p) => ids.add(p.id)));
        _page = 1;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loading = false;
        if (_items.isEmpty) _error = e.toString();
      });
      if (_items.isNotEmpty) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(Translations.of(context).common.error)),
        );
      }
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _loadFirst(fromRefresh: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _loadMore({bool force = false}) async {
    if (_loading || _loadingMore || _refreshing || !_hasNext) return;
    if (_moreError && !force) return;
    final gen = _generation;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _repo.posts(next);
      if (!mounted || gen != _generation) return;
      final ids = _items.map((p) => p.id).toSet();
      setState(() {
        _items.addAll(res.items.where((p) => ids.add(p.id)));
        _page = next;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _loadingMore = false;
        _moreError = true;
      });
    }
  }

  Widget _buildFooter(Translations t) {
    Widget child;
    if (_loadingMore) {
      child = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (_moreError) {
      child = TextButton(
        onPressed: () => _loadMore(force: true),
        child: Text(t.common.retry),
      );
    } else if (_hasNext) {
      child = TextButton(
        onPressed: () => _loadMore(),
        child: Text(t.common.loadMore),
      );
    } else {
      child = Text(
        t.common.noMore,
        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();

    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: () => _loadFirst());
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [SizedBox(height: 280, child: EmptyView())],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i >= _items.length) return _buildFooter(t);
          final post = _items[i];
          return _PostTile(
            post: post,
            config: config,
            onTap: () => context.router.pushPath('/posts/${post.id}'),
          );
        },
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({
    required this.post,
    required this.config,
    required this.onTap,
  });

  final PostCard post;
  final HgRuntimeConfig config;
  final VoidCallback onTap;

  String _shortDate(String raw) {
    final s = raw.trim();
    if (s.length >= 10) return s.substring(0, 10);
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final cover = config.resolveCover(post.cover ?? '');
    final title = post.title.trim().isEmpty ? post.id : post.title.trim();
    final tags = (post.tags ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();
    final createdAt = _shortDate(post.createdAt ?? '');
    final hot = post.hot ?? 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 120,
                height: 80,
                child: CoverImage(url: cover),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final tag in tags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 13,
                        color: Colors.orange.shade700,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$hot',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const Spacer(),
                      if (createdAt.isNotEmpty)
                        Text(
                          createdAt,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

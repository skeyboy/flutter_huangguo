import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';
import 'paged_video_grid.dart';

/// 排序筛选页：加载排序方式后以 auto_route Tab 的 PageView 模式展示，
/// 顶部 Chips 与页面左右滑动双向同步。
@RoutePage()
class SortVideosPage extends StatefulWidget {
  const SortVideosPage({super.key});

  @override
  State<SortVideosPage> createState() => _SortVideosPageState();
}

class _SortVideosPageState extends State<SortVideosPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  List<SortItem> _options = const [];
  List<PageRouteInfo>? _tabRoutes;
  bool _loading = true;
  String? _error;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final options = await _repo.sortOptions();
      if (!mounted || gen != _gen) return;
      final usable = options
          .where((item) => item.route.trim().isNotEmpty)
          .toList(growable: false);
      setState(() {
        _options = usable;
        // 缓存路由实例：PageRouteInfo 未按值比较，避免父级 rebuild 时
        // AutoTabsRouter 误判 routes 变化而 replaceAll 重建所有 Tab。
        _tabRoutes = [
          for (final option in usable) SortVideosListRoute(sort: option.route),
        ];
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('排序筛选')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView();
    if (_error != null) {
      return ErrorView(message: _error, onRetry: _loadOptions);
    }
    if (_options.isEmpty) {
      return const EmptyView();
    }
    return AutoTabsRouter.pageView(
      routes: _tabRoutes,
      builder: (context, child, pageController) {
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: _SortPills(
                options: _options,
                pageController: pageController,
              ),
            ),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}

/// 排序筛选 Chips：点击切换页面，页面左右滑动时同步选中并滚动到可见区。
class _SortPills extends StatefulWidget {
  const _SortPills({
    required this.options,
    required this.pageController,
  });

  final List<SortItem> options;
  final PageController pageController;

  @override
  State<_SortPills> createState() => _SortPillsState();
}

class _SortPillsState extends State<_SortPills> {
  final _listKey = GlobalKey();
  final _scroll = ScrollController();
  final _pillKeys = <GlobalKey>[];
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _syncKeys();
    widget.pageController.addListener(_onPageChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPageChanged());
  }

  @override
  void didUpdateWidget(covariant _SortPills oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageController != widget.pageController) {
      oldWidget.pageController.removeListener(_onPageChanged);
      widget.pageController.addListener(_onPageChanged);
    }
    _syncKeys();
    _onPageChanged();
  }

  @override
  void dispose() {
    widget.pageController.removeListener(_onPageChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _syncKeys() {
    while (_pillKeys.length > widget.options.length) {
      _pillKeys.removeLast();
    }
    while (_pillKeys.length < widget.options.length) {
      _pillKeys.add(GlobalKey());
    }
  }

  void _onPageChanged() {
    if (!mounted || widget.options.isEmpty || !widget.pageController.hasClients) {
      return;
    }
    final index = (widget.pageController.page ?? 0)
        .round()
        .clamp(0, widget.options.length - 1);
    if (index == _selected) return;
    setState(() => _selected = index);
    _ensureVisible(index);
  }

  /// 仅滚动 Chips 列表到可见区，避免 Scrollable.ensureVisible 连带滚动
  /// 外层 PageView 而打断左右滑动。
  void _ensureVisible(int index) {
    final pillContext = _pillKeys[index].currentContext;
    final listContext = _listKey.currentContext;
    if (pillContext == null || listContext == null || !_scroll.hasClients) {
      return;
    }
    final pillBox = pillContext.findRenderObject() as RenderBox?;
    final listBox = listContext.findRenderObject() as RenderBox?;
    if (pillBox == null ||
        listBox == null ||
        !pillBox.hasSize ||
        !listBox.hasSize) {
      return;
    }
    const pad = 12.0;
    final rect =
        pillBox.localToGlobal(Offset.zero, ancestor: listBox) & pillBox.size;
    final left = rect.left - pad;
    final right = rect.right + pad;
    final offset = _scroll.offset;
    final viewport = _scroll.position.viewportDimension;
    double target = offset;
    if (left < offset) {
      target = left;
    } else if (right > offset + viewport) {
      target = right - viewport;
    } else {
      return;
    }
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _select(int index) {
    if (index == _selected || !widget.pageController.hasClients) return;
    widget.pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    _ensureVisible(index);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: _listKey,
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      itemCount: widget.options.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final item = widget.options[i];
        final name = item.name.trim().isEmpty ? item.route : item.name;
        return FilterPill(
          key: _pillKeys[i],
          label: name,
          selected: i == _selected,
          onTap: () => _select(i),
        );
      },
    );
  }
}

/// 排序筛选的单个 Tab 页：按指定排序 route 分页展示作品。
@RoutePage()
class SortVideosListPage extends StatelessWidget {
  const SortVideosListPage({
    super.key,
    @PathParam('sort') required this.sort,
  });

  final String sort;

  @override
  Widget build(BuildContext context) {
    final repo = GetIt.I<HuangguoRepository>();
    return PagedVideoGrid(
      key: PageStorageKey<String>('sort-$sort'),
      fetchPage: (page) => repo.sortVideos(sort, page),
    );
  }
}

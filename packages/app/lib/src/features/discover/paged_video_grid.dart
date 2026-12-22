import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 分页作品网格：3 列 SliverGrid（虚拟列表）+ 上拉加载 + 下拉刷新。
///
/// 通过外部 `key`（如 ValueKey(route)）区分筛选维度，key 变化时重建 State，
/// 自然完成分页重置与滚动到顶部。
class PagedVideoGrid extends StatefulWidget {
  const PagedVideoGrid({
    required this.fetchPage,
    this.onTotal,
    super.key,
  });

  /// 按页码拉取一页数据（页码从 1 开始）
  final Future<Paged<VideoCard>> Function(int page) fetchPage;

  /// 首屏/刷新成功后回调总条数
  final ValueChanged<int>? onTotal;

  @override
  State<PagedVideoGrid> createState() => _PagedVideoGridState();
}

class _PagedVideoGridState extends State<PagedVideoGrid> {
  final _scroll = ScrollController();
  final _items = <VideoCard>[];
  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _refreshing = false;
  bool _moreError = false;
  String? _error;
  int _generation = 0;
  DateTime _lastScrollCheck = DateTime.fromMillisecondsSinceEpoch(0);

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
    // 滑动每帧都会触发监听，节流到 80ms 一次，降低高速滑动时的布局/状态检查开销
    final now = DateTime.now();
    if (now.difference(_lastScrollCheck) < const Duration(milliseconds: 80)) {
      return;
    }
    _lastScrollCheck = now;
    if (_loading || _loadingMore || _refreshing || !_hasNext) return;
    final pos = _scroll.position;
    // 提前一屏预取下一页，隐藏网络耗时
    if (pos.pixels >= pos.maxScrollExtent - 600) {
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
      final res = await widget.fetchPage(1);
      if (!mounted || gen != _generation) return;
      final ids = <String>{};
      setState(() {
        _items
          ..clear()
          ..addAll(res.items.where((c) => ids.add(c.id)));
        _page = 1;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loading = false;
      });
      widget.onTotal?.call(res.total);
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
      final res = await widget.fetchPage(next);
      if (!mounted || gen != _generation) return;
      final ids = _items.map((c) => c.id).toSet();
      setState(() {
        _items.addAll(res.items.where((c) => ids.add(c.id)));
        _page = next;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loadingMore = false;
      });
      if (res.total > 0) widget.onTotal?.call(res.total);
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
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        scrollCacheExtent: const ScrollCacheExtent.pixels(800),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 14,
                childAspectRatio: 0.56,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final card = _items[i];
                  return RepaintBoundary(
                    child: VideoCardTile(
                      card: card,
                      config: config,
                      onTap: () => context.router.pushPath('/detail/${card.id}'),
                    ),
                  );
                },
                childCount: _items.length,
              ),
            ),
          ),
          SliverToBoxAdapter(child: _buildFooter(t)),
        ],
      ),
    );
  }
}

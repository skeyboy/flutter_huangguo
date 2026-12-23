import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../providers/home_providers.dart';
import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 首页分区「更多」页：按类型分页加载作品网格，滚动到底自动加载下一页。
@RoutePage()
class SectionMorePage extends ConsumerStatefulWidget {
  const SectionMorePage({
    super.key,
    @PathParam('type') required this.type,
    @PathParam('id') required this.id,
    @QueryParam('title') this.title,
  });

  /// 分区类型：featured（精选推荐）/ latest（最近上新）/ cate（分类推荐）
  final String type;

  /// cate 类型时为 cate_id，其余类型传占位值 0
  final String id;

  /// 页面标题（由首页分区标题透传）
  final String? title;

  @override
  ConsumerState<SectionMorePage> createState() => _SectionMorePageState();
}

class _SectionMorePageState extends ConsumerState<SectionMorePage> {
  final _items = <VideoCard>[];
  final _scroll = ScrollController();
  int _page = 1;
  bool _hasNext = true;
  bool _busy = false;
  bool _loadingMore = false;
  String? _error;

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
    if (pos.pixels >= pos.maxScrollExtent - 320) {
      _loadMore();
    }
  }

  Future<Paged<VideoCard>> _fetch(int page) {
    switch (widget.type) {
      case 'featured':
        return ref.read(recommendListProvider(page).future);
      case 'latest':
        return ref.read(latestListProvider(page).future);
      case 'original':
        return GetIt.I<HuangguoRepository>().originalVideos(page, size: 20);
      default:
        return ref.read(cateVideoListProvider(widget.id, page).future);
    }
  }

  Future<void> _loadFirst() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await _fetch(1);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(res.items);
        _page = 1;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _busy || !_hasNext) return;
    setState(() => _loadingMore = true);
    try {
      final next = _page + 1;
      final res = await _fetch(next);
      if (!mounted) return;
      final ids = _items.map((e) => e.id).toSet();
      setState(() {
        _items.addAll(res.items.where((c) => !ids.contains(c.id)));
        _page = next;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  String _title(Translations t) {
    final passed = widget.title ?? '';
    if (passed.isNotEmpty) return passed;
    switch (widget.type) {
      case 'featured':
        return t.home.featured;
      case 'latest':
        return t.home.latest;
      case 'original':
        return t.home.original;
      default:
        return t.home.more;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    return Scaffold(
      appBar: AppBar(title: Text(_title(t))),
      body: _buildBody(t, config),
    );
  }

  Widget _buildBody(Translations t, HgRuntimeConfig config) {
    if (_busy && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadFirst,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [SizedBox(height: 240, child: EmptyView())],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadFirst,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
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
                  return VideoCardTile(
                    card: card,
                    config: config,
                    onTap: () => context.router.pushPath('/detail/${card.id}'),
                  );
                },
                childCount: _items.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: _loadingMore
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _hasNext
                        ? TextButton(
                            onPressed: _loadMore,
                            child: Text(t.common.loadMore),
                          )
                        : Text(
                            t.common.noMore,
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 12),
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

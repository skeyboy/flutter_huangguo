import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 标签筛选列表页：按标签名展示对应作品（上拉加载更多 / 下拉刷新）。
@RoutePage()
class TagVideosPage extends StatefulWidget {
  const TagVideosPage({
    super.key,
    @PathParam('tag') required this.tag,
  });

  final String tag;

  @override
  State<TagVideosPage> createState() => _TagVideosPageState();
}

class _TagVideosPageState extends State<TagVideosPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _videos = <VideoCard>[];
  final _seenIds = <String>{};

  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;

  /// 请求序号：标签变更后丢弃旧请求的结果
  int _seq = 0;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void didUpdateWidget(covariant TagVideosPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tag != widget.tag) {
      _loadFirst();
    }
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
    if (pos.maxScrollExtent - pos.pixels <= 320) {
      _loadMore();
    }
  }

  void _append(List<VideoCard> list) {
    for (final v in list) {
      if (_seenIds.add(v.id)) {
        _videos.add(v);
      }
    }
  }

  Future<void> _loadFirst() async {
    final seq = ++_seq;
    final tag = widget.tag;
    setState(() {
      _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
      _videos.clear();
      _seenIds.clear();
      _page = 1;
      _total = 0;
      _hasNext = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final res = await _repo.videosByTag(tag, 1, size: _pageSize);
      if (!mounted || seq != _seq) return;
      setState(() {
        _append(res.items);
        _page = res.page <= 0 ? 1 : res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    final seq = ++_seq;
    final tag = widget.tag;
    final fallbackError = Translations.of(context).common.error;
    try {
      final res = await _repo.videosByTag(tag, 1, size: _pageSize);
      if (!mounted || seq != _seq) return;
      setState(() {
        _videos.clear();
        _seenIds.clear();
        _append(res.items);
        _page = res.page <= 0 ? 1 : res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _error = null;
        _moreError = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        if (_videos.isEmpty) {
          _error = fallbackError;
          _loading = false;
        }
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _repo.videosByTag(widget.tag, next, size: _pageSize);
      if (!mounted || seq != _seq) return;
      setState(() {
        _append(res.items);
        _page = res.page <= 0 ? next : res.page;
        _total = res.total > 0 ? res.total : _total;
        _hasNext = res.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        _moreError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('#${widget.tag}')),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading) {
      return const LoadingView();
    }
    if (_error != null && _videos.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    final config = GetIt.I<HgRuntimeConfig>();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.sell_outlined,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      t.tag.filtered,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_total > 0)
                    Text(
                      '$_total ${t.tag.unit}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_videos.isEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 260,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inbox_outlined,
                          size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(t.tag.empty),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.56,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final card = _videos[i];
                    return VideoCardTile(
                      card: card,
                      config: config,
                      onTap: () =>
                          context.router.pushPath('/detail/${card.id}'),
                    );
                  },
                  childCount: _videos.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(child: _footer(t)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _footer(Translations t) {
    if (_loadingMore) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (_moreError) {
      return TextButton(onPressed: _loadMore, child: Text(t.common.retry));
    }
    if (_hasNext) {
      return TextButton(onPressed: _loadMore, child: Text(t.common.loadMore));
    }
    return Text(
      t.common.noMore,
      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
    );
  }
}

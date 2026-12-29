import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 专题详情页：头部信息 + 相关专题 + 作品网格（上拉加载更多 / 下拉刷新）。
@RoutePage()
class TopicDetailPage extends StatefulWidget {
  const TopicDetailPage({
    super.key,
    @PathParam('slug') required this.slug,
  });

  final String slug;

  @override
  State<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends State<TopicDetailPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _videos = <VideoCard>[];
  final _seenIds = <String>{};

  TopicItem? _topic;
  List<TopicItem> _related = const [];
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;

  /// 请求序号：slug 变更后丢弃旧请求的结果
  int _seq = 0;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void didUpdateWidget(covariant TopicDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) {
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

  int _append(List<VideoCard> list) {
    var added = 0;
    for (final v in list) {
      if (_seenIds.add(v.id)) {
        _videos.add(v);
        added++;
      }
    }
    return added;
  }

  /// 是否还有下一页：优先使用接口分页信息（归一化后已包含 pages/page）
  bool _moreAvailable(TopicDetail res) {
    final cur = (res.page ?? 1) <= 0 ? 1 : res.page!;
    final pages = res.pages ?? 1;
    if (pages > cur) return true;
    final total = res.total ?? 0;
    if (total > 0) return false;
    return (res.videos?.length ?? 0) >= _pageSize;
  }

  Future<void> _loadFirst() async {
    final seq = ++_seq;
    final slug = widget.slug;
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
      _topic = null;
      _related = const [];
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final res = await _repo.topicDetail(slug, 1);
      if (!mounted || seq != _seq) return;
      final list = res.videos ?? const <VideoCard>[];
      _append(list);
      setState(() {
        _topic = res.topic;
        _related = res.related ?? const [];
        _total = res.total ?? 0;
        _page = (res.page ?? 1) <= 0 ? 1 : res.page!;
        _hasNext = _moreAvailable(res);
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
    final slug = widget.slug;
    final fallbackError = Translations.of(context).common.error;
    try {
      final res = await _repo.topicDetail(slug, 1);
      if (!mounted || seq != _seq) return;
      final list = res.videos ?? const <VideoCard>[];
      setState(() {
        _videos.clear();
        _seenIds.clear();
        _append(list);
        _topic = res.topic;
        _related = res.related ?? const [];
        _total = res.total ?? 0;
        _page = (res.page ?? 1) <= 0 ? 1 : res.page!;
        _hasNext = _moreAvailable(res);
        _error = null;
        _moreError = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        if (_topic == null) {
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
      final res = await _repo.topicDetail(widget.slug, next);
      if (!mounted || seq != _seq) return;
      final list = res.videos ?? const <VideoCard>[];
      _append(list);
      setState(() {
        _page = next;
        _hasNext = _moreAvailable(res);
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

  void _openTopic(TopicItem item) {
    final slug = (item.slug ?? '').trim();
    final target = slug.isNotEmpty ? slug : item.id;
    if (target == widget.slug) return;
    context.router.replacePath('/topic/$target');
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_topic?.title ?? t.nav.topic)),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading) {
      return const LoadingView();
    }
    if (_error != null && _topic == null) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    final topic = _topic;
    if (topic == null) {
      return const EmptyView();
    }
    final config = GetIt.I<HgRuntimeConfig>();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _TopicHeader(
              topic: topic,
              related: _related,
              total: _total,
              onTapRelated: _openTopic,
            ),
          ),
          if (_videos.isEmpty)
            const SliverToBoxAdapter(
              child: SizedBox(height: 220, child: EmptyView()),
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

class _TopicHeader extends StatelessWidget {
  const _TopicHeader({
    required this.topic,
    required this.related,
    required this.total,
    required this.onTapRelated,
  });

  final TopicItem topic;
  final List<TopicItem> related;
  final int total;
  final ValueChanged<TopicItem> onTapRelated;

  @override
  Widget build(BuildContext context) {
    final config = GetIt.I<HgRuntimeConfig>();
    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(topic.cover ?? '');
    final intro = (topic.intro ?? '').trim();
    final count = total > 0 ? total : (topic.videoCount ?? 0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 7,
              child: CoverImage(url: cover),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            topic.title.trim().isEmpty ? topic.id : topic.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (intro.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              intro,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.video_library_outlined,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                '共 $count 部作品',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: related
                  .map(
                    (r) => ActionChip(
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: Text(
                          r.title.trim().isEmpty ? r.id : r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onTapRelated(r),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

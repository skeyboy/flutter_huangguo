import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';

/// 图文列表页：虚拟列表分页加载，点击进入图文详情。
@RoutePage()
class PostsPage extends StatefulWidget {
  const PostsPage({super.key});

  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _items = <PostCard>[];
  final _seenIds = <String>{};

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;

  /// 请求序号：重新加载后丢弃旧请求的结果
  int _seq = 0;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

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
    if (pos.maxScrollExtent - pos.pixels <= 320) {
      _loadMore();
    }
  }

  int _append(List<PostCard> list) {
    var added = 0;
    for (final p in list) {
      if (_seenIds.add(p.id)) {
        _items.add(p);
        added++;
      }
    }
    return added;
  }

  Future<void> _loadFirst() async {
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _moreError = false;
      _error = null;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = true;
    });
    try {
      final res = await _repo.posts(1);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page <= 0 ? 1 : res.page;
        _hasNext = added > 0 &&
            (res.hasNext || res.items.length >= _pageSize);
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

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _repo.posts(next);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext = added > 0 &&
            (res.hasNext || res.items.length >= _pageSize);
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
    final config = GetIt.I<HgRuntimeConfig>();
    return Scaffold(
      appBar: AppBar(title: Text(t.discover.posts)),
      body: _buildBody(t, config),
    );
  }

  Widget _buildBody(Translations t, HgRuntimeConfig config) {
    if (_loading) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: t.common.error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      final scheme = Theme.of(context).colorScheme;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.article_outlined,
              size: 48,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(t.posts.empty),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        if (_scroll.hasClients) _scroll.jumpTo(0);
        await _loadFirst();
      },
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(child: _footer(t)),
            );
          }
          final post = _items[i];
          return _PostCardTile(
            post: post,
            config: config,
            onTap: () => context.router.pushPath('/posts/${post.id}'),
            onTagTap: (tag) {
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                SnackBar(
                  content: Text(t.posts.tagHint),
                  duration: const Duration(seconds: 1),
                ),
              );
              context.router.push(TagVideosRoute(tag: tag));
            },
          );
        },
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

class _PostCardTile extends StatelessWidget {
  const _PostCardTile({
    required this.post,
    required this.config,
    required this.onTap,
    required this.onTagTap,
  });

  final PostCard post;
  final HgRuntimeConfig config;
  final VoidCallback onTap;
  final ValueChanged<String> onTagTap;

  String _shortTime(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return '';
    return s.length > 16 ? s.substring(0, 16) : s;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(post.cover ?? '');
    final tags = post.tags ?? const <String>[];
    final hot = post.hot ?? 0;
    final time = _shortTime(post.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cover.isNotEmpty)
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CoverImage(url: cover),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title.trim().isEmpty
                          ? Translations.of(context).discover.posts
                          : post.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: tags
                            .map(
                              (tag) => InkWell(
                                onTap: () => onTagTap(tag),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (hot > 0) ...[
                          Icon(
                            Icons.local_fire_department_outlined,
                            size: 14,
                            color: Colors.deepOrange.shade400,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            formatCompactCount(context, hot),
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (time.isNotEmpty)
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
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
      ),
    );
  }
}

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/auth_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 作者主页：资料 / 统计 / 关注 + 「作品 / 图文」两个分页列表。
@RoutePage()
class AuthorPage extends ConsumerStatefulWidget {
  const AuthorPage({super.key, @PathParam('id') required this.id});

  final String id;

  @override
  ConsumerState<AuthorPage> createState() => _AuthorPageState();
}

class _AuthorPageState extends ConsumerState<AuthorPage> {
  static const _pageSize = 20;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  AuthorProfile? _profile;
  AuthorStats? _stats;
  bool _loading = true;
  String? _error;
  bool _following = false;
  int _followers = 0;
  bool _followBusy = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant AuthorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) _loadProfile();
  }

  Future<void> _loadProfile() async {
    final gen = ++_gen;
    final loggedIn = ref.read(authProvider).value?.loggedIn ?? false;
    setState(() {
      _loading = true;
      _error = null;
      _profile = null;
      _stats = null;
      _followBusy = false;
    });
    try {
      final profile = await _repo.author(widget.id);
      AuthorStats? stats;
      try {
        stats = await _repo.authorStats(widget.id);
      } catch (_) {
        // 统计接口失败不影响资料主体展示
      }
      var following = profile.isFollowing ?? false;
      if (!loggedIn || profile.isFollowing == null) {
        try {
          final local = await GetIt.I<LocalLibraryRepository>()
              .watchFollows()
              .first;
          if (local.any((item) => item.targetId == widget.id)) {
            following = true;
          }
        } catch (_) {}
      }
      if (!mounted || gen != _gen) return;
      setState(() {
        _profile = profile;
        _stats = stats;
        _following = following;
        _followers = _firstPositive(profile.followers, stats?.followers) ?? 0;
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

  /// 关注按钮：乐观更新 + 本地优先写入 + 失败回滚，免登录也可关注。
  Future<void> _toggleFollow(bool loggedIn) async {
    if (_followBusy || _profile == null) return;
    final previous = _following;
    final next = !previous;
    final previousFollowers = _followers;
    final optimisticFollowers = previousFollowers + (next ? 1 : -1);
    setState(() {
      _followBusy = true;
      _following = next;
      _followers = optimisticFollowers < 0 ? 0 : optimisticFollowers;
    });
    void rollback() {
      if (!mounted) return;
      setState(() {
        _following = previous;
        _followers = previousFollowers;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(Translations.of(context).common.error)),
      );
    }

    final profile = _profile;
    final authorId = int.tryParse(widget.id) ?? 0;
    if (authorId > 0) {
      try {
        await GetIt.I<LocalLibraryRepository>().setFollowed(
          authorId: authorId,
          value: next,
          nickname: profile?.nickname,
          avatar: profile?.avatar,
          avatarColor: profile?.avatarColor,
          sign: profile?.sign,
        );
      } catch (_) {
        rollback();
        if (mounted) setState(() => _followBusy = false);
        return;
      }
    }
    if (loggedIn) {
      try {
        await _repo.setFollow(widget.id, next);
      } catch (_) {
        if (authorId > 0) {
          try {
            await GetIt.I<LocalLibraryRepository>().setFollowed(
              authorId: authorId,
              value: previous,
              // 补偿入队：远端失败后让后续同步重放「回滚值」
              enqueue: true,
            );
          } catch (_) {}
        }
        rollback();
      }
    }
    if (mounted) setState(() => _followBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final loggedIn = ref.watch(authProvider).value?.loggedIn ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('作者主页')),
      body: _buildBody(t, loggedIn),
    );
  }

  Widget _buildBody(Translations t, bool loggedIn) {
    final profile = _profile;
    if (_loading) return const LoadingView();
    if (_error != null && profile == null) {
      return ErrorView(message: _error, onRetry: _loadProfile);
    }
    if (profile == null) return const EmptyView();

    final stats = _stats;
    final numbers = _AuthorNumbers(
      videos: _firstPositive(profile.videoCount, stats?.videoCount) ?? 0,
      posts: _firstPositive(profile.postCount, stats?.postCount) ?? 0,
      followers: _followers,
      likes: _firstPositive(profile.likeCount, stats?.likeCount) ?? 0,
    );

    return DefaultTabController(
      key: ValueKey(widget.id),
      length: 2,
      child: Column(
        children: [
          _buildHeader(profile, numbers, loggedIn),
          TabBar(
            labelColor: Theme.of(context).colorScheme.primary,
            tabs: [
              Tab(text: '作品 (${numbers.videos})'),
              Tab(text: '图文 (${numbers.posts})'),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              children: [
                _PagedList<VideoCard>(
                  key: ValueKey('${widget.id}-videos'),
                  grid: true,
                  emptyText: '暂无作品',
                  fetchPage: (page) =>
                      _repo.authorVideos(widget.id, page, size: _pageSize),
                  idOf: (card) => card.id,
                  itemBuilder: (context, card) => VideoCardTile(
                    card: card,
                    config: GetIt.I<HgRuntimeConfig>(),
                    onTap: () => context.router.push(DetailRoute(id: card.id)),
                  ),
                ),
                _PagedList<PostCard>(
                  key: ValueKey('${widget.id}-posts'),
                  grid: false,
                  emptyText: '暂无图文',
                  fetchPage: (page) =>
                      _repo.authorPosts(widget.id, page, size: _pageSize),
                  idOf: (post) => post.id,
                  itemBuilder: (context, post) => _AuthorPostTile(
                    post: post,
                    config: GetIt.I<HgRuntimeConfig>(),
                    onTap: () =>
                        context.router.push(PostDetailRoute(id: post.id)),
                    onTagTap: (tag) =>
                        context.router.push(TagVideosRoute(tag: tag)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    AuthorProfile profile,
    _AuthorNumbers numbers,
    bool loggedIn,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final avatarUrl = GetIt.I<HgRuntimeConfig>().resolveCover(
      profile.avatar ?? '',
    );
    final name = (profile.nickname ?? '').trim().isEmpty
        ? widget.id
        : profile.nickname!.trim();
    final letter = name.isEmpty ? '?' : name.substring(0, 1);
    final bio = (profile.sign ?? '').trim().isNotEmpty
        ? profile.sign!.trim()
        : (profile.desc ?? '').trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: _avatarColor(profile.avatarColor ?? ''),
                child: avatarUrl.isEmpty
                    ? Text(
                        letter,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : ClipOval(
                        child: CoverImage(url: avatarUrl, memCacheWidth: 160),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ID: ${widget.id}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _FollowButton(
                following: _following,
                busy: _followBusy,
                onTap: () => _toggleFollow(loggedIn),
              ),
            ],
          ),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              bio,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              _StatItem(label: '作品数', value: _formatCount(numbers.videos)),
              _StatItem(label: '粉丝', value: _formatCount(numbers.followers)),
              _StatItem(label: '获赞', value: _formatCount(numbers.likes)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthorNumbers {
  const _AuthorNumbers({
    required this.videos,
    required this.posts,
    required this.followers,
    required this.likes,
  });

  final int videos;
  final int posts;
  final int followers;
  final int likes;
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({
    required this.following,
    required this.busy,
    required this.onTap,
  });

  final bool following;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const SizedBox(
        width: 36,
        height: 36,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (following) {
      return OutlinedButton(onPressed: onTap, child: const Text('已关注'));
    }
    return FilledButton(onPressed: onTap, child: const Text('关注'));
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AuthorPostTile extends StatelessWidget {
  const _AuthorPostTile({
    required this.post,
    required this.config,
    required this.onTap,
    required this.onTagTap,
  });

  final PostCard post;
  final HgRuntimeConfig config;
  final VoidCallback onTap;
  final ValueChanged<String> onTagTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(post.cover ?? '');
    final tags = post.tags ?? const <String>[];
    final hot = post.hot ?? 0;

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
                      post.title.trim().isEmpty ? post.id : post.title,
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
                    if (hot > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_outlined,
                            size: 14,
                            color: Colors.deepOrange.shade400,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            _formatCount(hot),
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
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

/// 通用分页列表：ScrollController 触底加载 + 下拉刷新 + 去重 + 重试。
class _PagedList<T> extends StatefulWidget {
  const _PagedList({
    required this.fetchPage,
    required this.idOf,
    required this.itemBuilder,
    required this.emptyText,
    required this.grid,
    super.key,
  });

  final Future<Paged<T>> Function(int page) fetchPage;
  final String Function(T item) idOf;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;
  final bool grid;

  @override
  State<_PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<_PagedList<T>> {
  final _scroll = ScrollController();
  final _items = <T>[];
  final _seen = <String>{};
  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _refreshing = false;
  bool _moreError = false;
  String? _error;
  int _gen = 0;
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
    final now = DateTime.now();
    if (now.difference(_lastScrollCheck) < const Duration(milliseconds: 80)) {
      return;
    }
    _lastScrollCheck = now;
    if (_loading || _loadingMore || _refreshing || !_hasNext) return;
    final pos = _scroll.position;
    if (pos.pixels >= pos.maxScrollExtent - 320) {
      _loadMore();
    }
  }

  int _append(List<T> list) {
    var added = 0;
    for (final item in list) {
      if (_seen.add(widget.idOf(item))) {
        _items.add(item);
        added++;
      }
    }
    return added;
  }

  Future<void> _loadFirst({bool fromRefresh = false}) async {
    final gen = ++_gen;
    setState(() {
      _items.clear();
      _seen.clear();
      _page = 1;
      _hasNext = true;
      if (!fromRefresh) _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
    });
    try {
      final res = await widget.fetchPage(1);
      if (!mounted || gen != _gen) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page > 0 ? res.page : 1;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= 20);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        if (_items.isEmpty) _error = e.toString();
      });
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
    final gen = _gen;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await widget.fetchPage(next);
      if (!mounted || gen != _gen) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page > 0 ? res.page : next;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= 20);
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loadingMore = false;
        _moreError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 260,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(widget.emptyText),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        scrollCacheExtent: const ScrollCacheExtent.pixels(600),
        slivers: [
          if (widget.grid)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.56,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => RepaintBoundary(
                    child: widget.itemBuilder(context, _items[i]),
                  ),
                  childCount: _items.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => RepaintBoundary(
                    child: widget.itemBuilder(context, _items[i]),
                  ),
                  childCount: _items.length,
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
      return TextButton(
        onPressed: () => _loadMore(force: true),
        child: Text(t.common.retry),
      );
    }
    if (_hasNext) {
      return TextButton(
        onPressed: () => _loadMore(),
        child: Text(t.common.loadMore),
      );
    }
    return Text(
      t.common.noMore,
      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
    );
  }
}

int? _firstPositive(int? a, int? b) {
  if (a != null && a > 0) return a;
  if (b != null && b > 0) return b;
  return null;
}

String _formatCount(int n) {
  if (n >= 100000000) return '${(n / 100000000).toStringAsFixed(1)}亿';
  if (n >= 10000) return '${(n / 10000).toStringAsFixed(1)}万';
  return '$n';
}

Color _avatarColor(String raw) {
  if (raw.startsWith('#') && raw.length == 7) {
    final value = int.tryParse(raw.substring(1), radix: 16);
    if (value != null) return Color(0xFF000000 | value);
  }
  return const Color(0xFF8C8C8C);
}

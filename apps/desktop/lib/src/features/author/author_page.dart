import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

/// 作者主页次级页：对应移动端 AuthorPage 的作品部分。
///
/// 由作品详情页作者入口进入，展示作者资料与分页作品网格，
/// 点击作品在当前详情列打开作品详情并支持返回作者页。
@RoutePage()
class AuthorPage extends ConsumerStatefulWidget {
  const AuthorPage({
    super.key,
    @PathParam('id') required this.id,
  });

  final String id;

  @override
  ConsumerState<AuthorPage> createState() => _AuthorPageState();
}

class _AuthorPageState extends ConsumerState<AuthorPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _items = <VideoCard>[];
  final _seenIds = <String>{};
  AuthorProfile? _profile;
  AuthorStats? _stats;
  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void didUpdateWidget(covariant AuthorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) _loadFirst();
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
    if (pos.maxScrollExtent - pos.pixels <= 240) _loadMore();
  }

  void _append(List<VideoCard> list) {
    for (final card in list) {
      if (_seenIds.add(card.id)) _items.add(card);
    }
  }

  Future<void> _loadFirst() async {
    final seq = ++_seq;
    final uid = widget.id;
    setState(() {
      _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
      _profile = null;
      _stats = null;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final results = await Future.wait([
        repo.author(uid),
        repo.authorVideos(uid, 1, size: _pageSize),
      ]);
      final profile = results[0] as AuthorProfile;
      final videos = results[1] as Paged<VideoCard>;
      AuthorStats? stats;
      try {
        stats = await repo.authorStats(uid);
      } catch (_) {
        // 统计接口失败不影响资料与作品展示
      }
      if (!mounted || seq != _seq) return;
      setState(() {
        _profile = profile;
        _stats = stats;
        _append(videos.items);
        _page = videos.page <= 0 ? 1 : videos.page;
        _hasNext = videos.items.isNotEmpty && videos.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _moreError || !_hasNext) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final res = await repo.authorVideos(widget.id, next, size: _pageSize);
      if (!mounted || seq != _seq) return;
      setState(() {
        _append(res.items);
        _page = res.page <= 0 ? next : res.page;
        _hasNext = res.items.isNotEmpty && res.hasNext;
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

  void _back() => ref.read(browseSelectionProvider.notifier).pop();

  void _openVideo(String id) {
    ref.read(browseSelectionProvider.notifier).select(VideoSelection(id));
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final config = runtimeConfigOrFallback();
    final profile = _profile;
    final title = profile?.displayName ?? '${t.desktop.author} #${widget.id}';

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(title: title, onBack: _back),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null && _items.isEmpty && profile == null
                    ? ErrorView(message: _error, onRetry: _loadFirst)
                    : Scrollbar(
                        controller: _scroll,
                        child: CustomScrollView(
                          controller: _scroll,
                          slivers: [
                            if (profile != null)
                              SliverToBoxAdapter(
                                child: _AuthorHeader(
                                  profile: profile,
                                  stats: _stats,
                                  config: config,
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 18, 16, 8),
                                child: Text(
                                  t.desktop.related,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            if (_items.isEmpty)
                              SliverToBoxAdapter(
                                child: SizedBox(
                                  height: 220,
                                  child: EmptyView(onRetry: _loadFirst),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  24,
                                ),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 160,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 14,
                                    childAspectRatio: 0.58,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final card = _items[index];
                                      final subtitle = [
                                        if ((card.episodeCount ?? 0) > 0)
                                          '${card.episodeCount} ${t.desktop.episodes}',
                                        if ((card.score ?? 0) > 0)
                                          '★ ${card.score!.toStringAsFixed(1)}',
                                      ].join(' · ');
                                      return PosterGridCard(
                                        title: card.title,
                                        cover: config.resolveCover(
                                          card.cover ?? card.image ?? '',
                                        ),
                                        subtitle:
                                            subtitle.isEmpty ? null : subtitle,
                                        badge: card.badge,
                                        onTap: () => _openVideo(card.id),
                                      );
                                    },
                                    childCount: _items.length,
                                  ),
                                ),
                              ),
                            SliverToBoxAdapter(child: _footer(t)),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _footer(Translations t) {
    final scheme = Theme.of(context).colorScheme;
    if (_loadingMore) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_moreError || _hasNext) {
      return Center(
        child: TextButton(
          onPressed: _loadMore,
          child: Text(_moreError ? t.common.retry : t.desktop.loadMore),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          t.desktop.noMore,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _AuthorHeader extends StatelessWidget {
  const _AuthorHeader({
    required this.profile,
    required this.stats,
    required this.config,
  });

  final AuthorProfile profile;
  final AuthorStats? stats;
  final HgRuntimeConfig config;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final followers =
        profile.followers ?? profile.followersCount ?? stats?.followers ?? 0;
    final works = stats?.videoCount ?? profile.videoCount ?? 0;
    final avatar = config.resolveCover(profile.avatar ?? '');
    final bio = (profile.sign ?? profile.desc ?? '').trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: scheme.primaryContainer,
            child: avatar.isEmpty
                ? Text(
                    profile.displayName.isEmpty
                        ? '?'
                        : profile.displayName.substring(0, 1),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  )
                : ClipOval(
                    child: CoverImage(url: avatar, memCacheWidth: 180),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  children: [
                    if (followers > 0)
                      Text(
                        '$followers ${Translations.of(context).desktop.followers}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    if (works > 0)
                      Text(
                        '$works ${Translations.of(context).desktop.topicWorks}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    bio,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

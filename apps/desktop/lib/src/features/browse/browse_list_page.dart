import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

export 'recommend_page.dart';

enum BrowseFeedMode { recommend, latest, hot }

@RoutePage()
class BrowseLatestPage extends StatelessWidget {
  const BrowseLatestPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const BrowseListView(mode: BrowseFeedMode.latest);
}

@RoutePage()
class BrowseHotPage extends StatelessWidget {
  const BrowseHotPage({super.key});

  @override
  Widget build(BuildContext context) => const BrowseListView(
        mode: BrowseFeedMode.hot,
      );
}

/// 最近上新 / 热播榜：与推荐页次级页一致的海报网格布局。
class BrowseListView extends ConsumerStatefulWidget {
  const BrowseListView({required this.mode, super.key});

  final BrowseFeedMode mode;

  @override
  ConsumerState<BrowseListView> createState() => _BrowseListViewState();
}

class _BrowseListViewState extends ConsumerState<BrowseListView> {
  final _scroll = ScrollController();
  final List<VideoCard> _items = [];
  final _seenIds = <String>{};
  int _page = 1;
  bool _hasNext = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;
  bool _initialized = false;

  HuangguoRepository? get _repo => tryGet<HuangguoRepository>();
  String _cover(String raw) => runtimeConfigOrFallback().resolveCover(raw);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
    if (pos.maxScrollExtent - pos.pixels <= 240) {
      _load(loadMore: true);
    }
  }

  void _append(List<VideoCard> list) {
    for (final card in list) {
      if (_seenIds.add(card.id)) _items.add(card);
    }
  }

  Future<void> _load({bool loadMore = false}) async {
    if (_loading || _loadingMore || _moreError) return;
    if (!loadMore && !_hasNext && _initialized) return;
    if (loadMore && !_hasNext) return;
    setState(() {
      if (loadMore) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
      _error = null;
    });
    try {
      final repo = _repo;
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      if (widget.mode == BrowseFeedMode.hot) {
        if (!loadMore) {
          final ranks = await repo.ranks('hot');
          final cards = ranks.map(
            (r) => VideoCard(
              id: r.videoId,
              title: r.title,
              cover: r.cover ?? '',
              score: r.score,
              episodeCount: r.episodeCount,
              isFinished: r.isFinished,
              tags: r.tags,
              hot: r.metricValue?.toInt(),
            ),
          );
          if (!mounted) return;
          setState(() {
            _items
              ..clear()
              ..addAll(cards);
            _seenIds
              ..clear()
              ..addAll(cards.map((c) => c.id));
            _hasNext = false;
            _initialized = true;
          });
        }
        return;
      }

      final nextPage = loadMore ? _page + 1 : 1;
      final paged = switch (widget.mode) {
        BrowseFeedMode.recommend => await repo.recommends(nextPage),
        BrowseFeedMode.latest => await repo.latest(nextPage),
        BrowseFeedMode.hot => throw StateError('unreachable'),
      };
      if (!mounted) return;
      setState(() {
        if (!loadMore) {
          _items.clear();
          _seenIds.clear();
        }
        _append(paged.items);
        _page = paged.page <= 0 ? nextPage : paged.page;
        _hasNext = paged.items.isNotEmpty && paged.hasNext;
        _initialized = true;
      });
    } catch (e) {
      if (!mounted) return;
      if (loadMore) {
        setState(() => _moreError = true);
      } else {
        setState(() => _error = '$e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _select(VideoCard card) {
    ref.read(browseSelectionProvider.notifier).select(VideoSelection(card.id));
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = ref.watch(browseSelectionProvider);

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Text(
              switch (widget.mode) {
                BrowseFeedMode.recommend => t.desktop.recommend,
                BrowseFeedMode.latest => t.desktop.latest,
                BrowseFeedMode.hot => t.desktop.hot,
              },
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: !_initialized && _loading
                ? const LoadingView()
                : _error != null && _items.isEmpty
                    ? ErrorView(message: _error, onRetry: () => _load())
                    : _items.isEmpty
                        ? EmptyView(onRetry: () => _load())
                        : Scrollbar(
                            controller: _scroll,
                            child: GridView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 160,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.58,
                              ),
                              itemCount: _items.length + 1,
                              itemBuilder: (context, index) {
                                if (index == _items.length) {
                                  return _footer(t);
                                }
                                final card = _items[index];
                                final subtitle = [
                                  if ((card.episodeCount ?? 0) > 0)
                                    '${card.episodeCount} ${t.desktop.episodes}',
                                  if ((card.score ?? 0) > 0)
                                    '★ ${card.score!.toStringAsFixed(1)}',
                                ].join(' · ');
                                return PosterGridCard(
                                  title: card.title,
                                  cover: _cover(
                                    card.cover ?? card.image ?? '',
                                  ),
                                  subtitle: subtitle.isEmpty ? null : subtitle,
                                  badge: card.badge,
                                  selected: selected is VideoSelection &&
                                      selected.id == card.id,
                                  onTap: () => _select(card),
                                );
                              },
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
          onPressed: () {
            setState(() => _moreError = false);
            _load(loadMore: true);
          },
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

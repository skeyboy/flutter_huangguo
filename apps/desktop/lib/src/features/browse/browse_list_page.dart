import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

enum BrowseFeedMode { recommend, latest, hot }

@RoutePage()
class BrowseRecommendPage extends StatelessWidget {
  const BrowseRecommendPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const BrowseListView(mode: BrowseFeedMode.recommend);
}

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

class BrowseListView extends ConsumerStatefulWidget {
  const BrowseListView({required this.mode, super.key});

  final BrowseFeedMode mode;

  @override
  ConsumerState<BrowseListView> createState() => _BrowseListViewState();
}

class _BrowseListViewState extends ConsumerState<BrowseListView> {
  final _scroll = ScrollController();
  final List<VideoCard> _items = [];
  int _page = 1;
  bool _hasNext = true;
  bool _loading = false;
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
    if (_scroll.position.extentAfter < 240 && !_loading && _hasNext) {
      _load(loadMore: true);
    }
  }

  Future<void> _load({bool loadMore = false}) async {
    if (_loading || (!loadMore && !_hasNext && _initialized)) return;
    setState(() {
      _loading = true;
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
        if (!loadMore) _items.clear();
        _items.addAll(paged.items);
        _page = paged.page;
        _hasNext = paged.hasNext;
        _initialized = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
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
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                            itemCount: _items.length + 1,
                            itemBuilder: (context, index) {
                              if (index == _items.length) {
                                if (_loading) {
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                if (!_hasNext) {
                                  return Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Center(
                                      child: Text(
                                        t.desktop.noMore,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return TextButton(
                                  onPressed: () => _load(loadMore: true),
                                  child: Text(t.desktop.loadMore),
                                );
                              }
                              final card = _items[index];
                              final isSelected =
                                  selected is VideoSelection &&
                                  selected.id == card.id;
                              final subtitle = [
                                if (card.authorName != null &&
                                    card.authorName!.isNotEmpty)
                                  card.authorName!,
                                if (card.episodeCount != null &&
                                    card.episodeCount! > 0)
                                  '${card.episodeCount} ${t.desktop.episodes}',
                                if (card.score != null && card.score! > 0)
                                  '★ ${card.score!.toStringAsFixed(1)}',
                              ].join(' · ');
                              return VideoTile(
                                title: card.title,
                                coverUrl: _cover(
                                  card.cover ?? card.image ?? '',
                                ),
                                subtitle: subtitle.isEmpty ? null : subtitle,
                                badge: card.badge,
                                selected: isSelected,
                                onTap: () => _select(card),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

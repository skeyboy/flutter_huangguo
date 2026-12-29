import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

/// 标签筛选次级页：对应移动端 TagVideosPage。
///
/// 从详情页标签入口进入，按标签分页展示作品，点击卡片打开作品详情。
@RoutePage()
class TagVideosPage extends ConsumerStatefulWidget {
  const TagVideosPage({
    super.key,
    @PathParam('tag') required this.tag,
  });

  final String tag;

  @override
  ConsumerState<TagVideosPage> createState() => _TagVideosPageState();
}

class _TagVideosPageState extends ConsumerState<TagVideosPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _items = <VideoCard>[];
  final _seenIds = <String>{};
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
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
  void didUpdateWidget(covariant TagVideosPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tag != widget.tag) _loadFirst();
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
    final tag = widget.tag;
    setState(() {
      _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _total = 0;
      _hasNext = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final res = await repo.videosByTag(tag, 1, size: _pageSize);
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
      final res = await repo.videosByTag(widget.tag, next, size: _pageSize);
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

  void _back() => ref.read(browseSelectionProvider.notifier).pop();

  void _openVideo(String id) {
    ref.read(browseSelectionProvider.notifier).select(VideoSelection(id));
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final config = runtimeConfigOrFallback();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(title: '#${widget.tag}', onBack: _back),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null && _items.isEmpty
                    ? ErrorView(message: _error, onRetry: _loadFirst)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.sell_outlined,
                                  size: 16,
                                  color: scheme.primary,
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
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: _items.isEmpty
                                ? EmptyView(
                                    message: t.tag.empty,
                                    onRetry: _loadFirst,
                                  )
                                : Scrollbar(
                                    controller: _scroll,
                                    child: GridView.builder(
                                      controller: _scroll,
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        8,
                                        16,
                                        24,
                                      ),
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
                                          cover: config.resolveCover(
                                            card.cover ?? card.image ?? '',
                                          ),
                                          subtitle:
                                              subtitle.isEmpty ? null : subtitle,
                                          badge: card.badge,
                                          onTap: () => _openVideo(card.id),
                                        );
                                      },
                                    ),
                                  ),
                          ),
                        ],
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

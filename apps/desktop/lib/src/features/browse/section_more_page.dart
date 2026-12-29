import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

/// 推荐页分区「更多」次级页：对应移动端 SectionMorePage。
///
/// 按 type 分页加载 original / featured / latest / cate 作品网格；
/// 点击卡片在右侧详情列打开作品详情，点击返回退回推荐页。
@RoutePage()
class SectionMorePage extends ConsumerStatefulWidget {
  const SectionMorePage({
    super.key,
    @PathParam('type') required this.type,
    @PathParam('id') required this.id,
    @QueryParam('title') this.title,
  });

  final String type;
  final String id;
  final String? title;

  @override
  ConsumerState<SectionMorePage> createState() => _SectionMorePageState();
}

class _SectionMorePageState extends ConsumerState<SectionMorePage> {
  final _scroll = ScrollController();
  final _items = <VideoCard>[];
  final _seenIds = <String>{};
  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirst());
  }

  @override
  void didUpdateWidget(covariant SectionMorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type || oldWidget.id != widget.id) {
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
    if (pos.maxScrollExtent - pos.pixels <= 240) {
      _loadMore();
    }
  }

  Future<Paged<VideoCard>> _fetch(int page) {
    final repo = tryGet<HuangguoRepository>();
    if (repo == null) {
      throw StateError('HuangguoRepository is not registered');
    }
    return switch (widget.type) {
      'featured' => repo.recommends(page),
      'latest' => repo.latest(page),
      'original' => repo.originalVideos(page, size: 20),
      _ => repo.videosByCate(widget.id, page),
    };
  }

  void _append(List<VideoCard> list) {
    for (final card in list) {
      if (_seenIds.add(card.id)) _items.add(card);
    }
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _moreError = false;
      _loadingMore = false;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = true;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      final res = await _fetch(1);
      if (!mounted) return;
      setState(() {
        _append(res.items);
        _page = res.page <= 0 ? 1 : res.page;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _moreError || !_hasNext) return;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _fetch(next);
      if (!mounted) return;
      setState(() {
        _append(res.items);
        _page = res.page <= 0 ? next : res.page;
        _hasNext = res.items.isNotEmpty && res.hasNext;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _moreError = true;
      });
    }
  }

  String _title(Translations t) {
    final passed = widget.title?.trim() ?? '';
    if (passed.isNotEmpty) return passed;
    return switch (widget.type) {
      'featured' => t.home.featured,
      'latest' => t.home.latest,
      'original' => t.home.original,
      _ => t.home.more,
    };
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
          DetailHeader(title: _title(t), onBack: _back),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null && _items.isEmpty
                    ? ErrorView(message: _error, onRetry: _loadFirst)
                    : _items.isEmpty
                        ? EmptyView(onRetry: _loadFirst)
                        : Scrollbar(
                            controller: _scroll,
                            child: GridView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                                  subtitle: subtitle.isEmpty ? null : subtitle,
                                  badge: card.badge,
                                  onTap: () => _openVideo(card.id),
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

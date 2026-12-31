import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/desktop_commands.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';

@RoutePage()
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final List<VideoCard> _results = [];
  List<String> _hotWords = [];
  List<String> _hotTags = [];
  List<String> _recent = [];
  String _query = '';
  int _page = 1;
  bool _hasNext = true;
  bool _loading = false;
  String? _error;

  CacheService? get _cache => tryGet<CacheService>();
  HuangguoRepository? get _repo => tryGet<HuangguoRepository>();
  String _cover(String raw) => runtimeConfigOrFallback().resolveCover(raw);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _recent = _cache?.recentSearches() ?? [];
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSuggestions());
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_query.isNotEmpty &&
        _scroll.position.extentAfter < 240 &&
        !_loading &&
        _hasNext) {
      _search(loadMore: true);
    }
  }

  Future<void> _loadSuggestions() async {
    final repo = _repo;
    if (repo == null) return;
    try {
      final words = await repo.searchHotWords();
      final tags = await repo.searchHotTags();
      if (mounted)
        setState(() {
          _hotWords = words;
          _hotTags = tags;
        });
    } catch (_) {
      // 热词拉取失败不影响手动搜索
    }
  }

  Future<void> _submit(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    _controller.text = q;
    await _cache?.addRecentSearch(q);
    if (!mounted) return;
    setState(() => _recent = _cache?.recentSearches() ?? []);
    await _search(query: q);
  }

  Future<void> _search({String? query, bool loadMore = false}) async {
    final q = query ?? _query;
    if (q.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      if (!loadMore || q != _query) {
        _query = q;
        _results.clear();
        _hasNext = true;
      }
    });
    final repo = _repo;
    if (repo == null) {
      if (mounted)
        setState(() => _error = 'HuangguoRepository is not registered');
      return;
    }
    try {
      final targetPage = loadMore ? _page + 1 : 1;
      final paged = await repo.search(q, targetPage);
      if (!mounted) return;
      setState(() {
        _results.addAll(paged.items);
        _page = paged.page;
        _hasNext = paged.hasNext;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = ref.watch(browseSelectionProvider);
    ref.listen(desktopSearchFocusProvider, (_, __) {
      if (mounted) _focus.requestFocus();
    });

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              onSubmitted: _submit,
              decoration: InputDecoration(
                hintText: t.desktop.searchPlaceholder,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: IconButton(
                  onPressed: () => _submit(_controller.text),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: _query.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_recent.isNotEmpty) ...[
                        Row(
                          children: [
                            Text(
                              t.desktop.recentSearch,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                unawaited(_cache?.clearRecentSearches());
                                setState(() => _recent = []);
                              },
                              child: Text(t.desktop.clear),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final word in _recent)
                              ActionChip(
                                label: Text(word),
                                onPressed: () => _submit(word),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (_hotWords.isNotEmpty) ...[
                        Text(
                          t.desktop.hotSearch,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final word in _hotWords.take(20))
                              ActionChip(
                                label: Text(word),
                                onPressed: () => _submit(word),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (_hotTags.isNotEmpty) ...[
                        Text(
                          t.desktop.hotTags,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final tag in _hotTags.take(20))
                              ActionChip(
                                label: Text('#$tag'),
                                onPressed: () => _submit(tag),
                              ),
                          ],
                        ),
                      ],
                    ],
                  )
                : _error != null && _results.isEmpty
                ? ErrorView(message: _error, onRetry: () => _search())
                : _results.isEmpty && !_loading
                ? EmptyView(message: t.desktop.searchEmpty)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 20),
                    itemCount: _results.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _results.length) {
                        if (_loading) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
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
                          onPressed: () => _search(loadMore: true),
                          child: Text(t.desktop.loadMore),
                        );
                      }
                      final card = _results[index];
                      final isSelected =
                          selected is VideoSelection && selected.id == card.id;
                      return VideoTile(
                        title: card.title,
                        coverUrl: _cover(card.cover ?? card.image ?? ''),
                        subtitle: [
                          if (card.authorName != null &&
                              card.authorName!.isNotEmpty)
                            card.authorName!,
                          if (card.episodeCount != null &&
                              card.episodeCount! > 0)
                            '${card.episodeCount} ${t.desktop.episodes}',
                        ].join(' · '),
                        badge: card.badge,
                        selected: isSelected,
                        onTap: () => ref
                            .read(browseSelectionProvider.notifier)
                            .select(VideoSelection(card.id)),
                        onPlayNow: () => context.router.root.push(
                          PlayerRoute(id: card.id, ep: 1),
                        ),
                        onShowDetail: () => ref
                            .read(browseSelectionProvider.notifier)
                            .select(VideoSelection(card.id)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

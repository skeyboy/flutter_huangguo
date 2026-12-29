import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 搜索页：最近搜索、热搜、热门标签与联想；搜索后分页展示结果。
@RoutePage()
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  final _items = <VideoCard>[];
  final _seenIds = <String>{};
  final _hotWords = <String>[];
  final _hotTags = <String>[];
  final _suggestWords = <String>[];
  final _suggestContent = <VideoCard>[];

  String _keyword = '';
  List<String> _recent = const [];
  Timer? _suggestTimer;
  int _suggestSeq = 0;

  int _page = 1;
  bool _hasNext = false;
  bool _loading = false;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;

  /// 请求序号：切换关键词后丢弃旧请求的结果
  int _seq = 0;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();
  CacheService get _cache => GetIt.I<CacheService>();

  /// 是否存在搜索会话（草稿输入或已提交的结果），用于决定取消入口与返回拦截。
  bool get _hasSearchSession =>
      _controller.text.isNotEmpty || _keyword.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _recent = _cache.recentSearches();
    _scroll.addListener(_onScroll);
    unawaited(_loadDiscovery());
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _suggestTimer?.cancel();
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDiscovery() async {
    try {
      final words = await _repo.searchHotWords();
      if (!mounted) return;
      setState(
        () => _hotWords
          ..clear()
          ..addAll(words),
      );
    } catch (e, st) {
      debugPrint('[HG Search] hot words failed: $e\n$st');
    }
    try {
      final tags = await _repo.searchHotTags();
      if (!mounted) return;
      setState(
        () => _hotTags
          ..clear()
          ..addAll(tags),
      );
    } catch (e, st) {
      debugPrint('[HG Search] hot tags failed: $e\n$st');
    }
  }

  /// 清空结果、联想与错误态，回到未搜索时的发现态展示。
  void _clearResults() {
    if (!mounted) return;
    setState(() {
      _keyword = '';
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = false;
      _loading = false;
      _loadingMore = false;
      _moreError = false;
      _error = null;
      _suggestWords.clear();
      _suggestContent.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// 回退到搜索前的状态：清空输入与结果、作废在途请求。
  /// [unfocus] 为 true 时同时收起键盘（用于取消/返回键），否则保留焦点便于继续输入。
  void _resetToDiscovery({bool unfocus = false}) {
    _suggestTimer?.cancel();
    _seq++;
    _suggestSeq++;
    _controller.clear();
    _clearResults();
    if (unfocus) FocusScope.of(context).unfocus();
  }

  void _cancelSearch() => _resetToDiscovery(unfocus: true);

  void _onDraftChanged(String raw) {
    final q = raw.trim();
    _suggestTimer?.cancel();
    _suggestSeq++;
    _seq++;
    _clearResults();
    if (q.isEmpty) return;
    final seq = _suggestSeq;
    _suggestTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_loadSuggest(q, seq));
    });
  }

  Future<void> _loadSuggest(String keyword, int seq) async {
    try {
      final result = await _repo.searchSuggest(keyword);
      if (!mounted || seq != _suggestSeq) return;
      setState(() {
        _suggestWords
          ..clear()
          ..addAll(result.words ?? const []);
        _suggestContent
          ..clear()
          ..addAll(result.content ?? const []);
      });
    } catch (e, st) {
      debugPrint('[HG Search] suggestions failed: $e\n$st');
    }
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
    for (final c in list) {
      if (_seenIds.add(c.id)) {
        _items.add(c);
        added++;
      }
    }
    return added;
  }

  void _reloadRecent() {
    final list = _cache.recentSearches();
    if (!mounted) return;
    setState(() => _recent = list);
  }

  void _submit(String raw) {
    final kw = raw.trim();
    if (kw.isEmpty) return;
    FocusScope.of(context).unfocus();
    _controller.value = TextEditingValue(
      text: kw,
      selection: TextSelection.collapsed(offset: kw.length),
    );
    _search(kw);
  }

  Future<void> _search(String keyword) async {
    final seq = ++_seq;
    _suggestTimer?.cancel();
    _suggestSeq++;
    setState(() {
      _keyword = keyword;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = false;
      _loading = true;
      _loadingMore = false;
      _moreError = false;
      _error = null;
      _suggestWords.clear();
      _suggestContent.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);

    try {
      await _cache.addRecentSearch(keyword);
    } catch (_) {
      // 本地历史写入失败不影响搜索
    }
    _reloadRecent();

    try {
      final res = await _repo.search(keyword, 1);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = 1;
        _hasNext = added > 0 && res.hasNext;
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
      final res = await _repo.search(_keyword, next);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext = added > 0 && res.hasNext;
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

  Future<void> _removeRecent(String keyword) async {
    try {
      await _cache.removeRecentSearch(keyword);
    } catch (_) {}
    _reloadRecent();
  }

  Future<void> _clearRecent() async {
    try {
      await _cache.clearRecentSearches();
    } catch (_) {}
    _reloadRecent();
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final active = _hasSearchSession;
    return PopScope(
      // 有输入或搜索结果时，先取消搜索回到发现态；再次返回才退出搜索页
      canPop: !active,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _cancelSearch();
      },
      child: Scaffold(
        appBar: AppBar(
          title: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: t.search.hint,
              border: InputBorder.none,
              isDense: true,
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: MaterialLocalizations.of(context)
                          .clearButtonTooltip,
                      onPressed: _resetToDiscovery,
                    ),
            ),
            onSubmitted: _submit,
            onChanged: _onDraftChanged,
          ),
          actions: [
            if (active)
              TextButton(
                onPressed: _cancelSearch,
                child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
              ),
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: t.search.result,
              onPressed: () => _submit(_controller.text),
            ),
          ],
        ),
        body: _keyword.isEmpty ? _buildRecent(t) : _buildResult(t),
      ),
    );
  }

  Widget _buildRecent(Translations t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (_recent.isNotEmpty) ...[
          _buildSectionTitle(
            t.search.recent,
            trailing: TextButton(
              onPressed: _clearRecent,
              child: Text(t.search.clear),
            ),
          ),
          _buildChips(_recent, onTap: _submit, onDelete: _removeRecent),
          const SizedBox(height: 16),
        ],
        if (_hotWords.isNotEmpty) ...[
          _buildSectionTitle(t.search.hot),
          _buildChips(_hotWords, onTap: _submit, highlighted: true),
          const SizedBox(height: 16),
        ],
        if (_hotTags.isNotEmpty) ...[
          _buildSectionTitle(t.search.hotTags),
          _buildChips(
            _hotTags,
            onTap: (tag) => context.router.push(TagVideosRoute(tag: tag)),
          ),
          const SizedBox(height: 16),
        ],
        if (_suggestWords.isNotEmpty) ...[
          _buildSectionTitle(t.search.suggest),
          _buildChips(_suggestWords, onTap: _submit, ghost: true),
          const SizedBox(height: 16),
        ],
        if (_suggestContent.isNotEmpty) ...[
          _buildSectionTitle(t.search.related),
          ..._suggestContent.map(_buildSuggestCard),
        ],
        if (_recent.isEmpty &&
            _hotWords.isEmpty &&
            _hotTags.isEmpty &&
            _suggestWords.isEmpty &&
            _suggestContent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 56),
            child: Column(
              children: [
                Icon(Icons.search, size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                Text(
                  t.search.hint,
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, {Widget? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildChips(
    List<String> words, {
    required void Function(String value) onTap,
    void Function(String value)? onDelete,
    bool highlighted = false,
    bool ghost = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: words
            .map(
              (word) => InputChip(
                label: Text(word),
                onPressed: () => onTap(word),
                onDeleted: onDelete == null ? null : () => onDelete(word),
                deleteIcon: const Icon(Icons.close, size: 16),
                backgroundColor: ghost
                    ? Colors.transparent
                    : highlighted
                    ? Colors.orange.shade50
                    : null,
                side: ghost ? BorderSide(color: Colors.grey.shade300) : null,
                visualDensity: VisualDensity.compact,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildSuggestCard(VideoCard card) {
    final config = GetIt.I<HgRuntimeConfig>();
    final cover = config.resolveCover(card.cover ?? card.image ?? '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => context.router.pushPath('/detail/${card.id}'),
        borderRadius: BorderRadius.circular(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 64,
                    height: 86,
                    child: CoverImage(url: cover, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (card.score ?? 0) > 0
                            ? '${Translations.of(context).detail.score} ${(card.score ?? 0).toStringAsFixed(1)}'
                            : '-',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(Translations t) {
    final config = GetIt.I<HgRuntimeConfig>();

    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: () => _search(_keyword));
    }
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(t.search.empty),
          ],
        ),
      );
    }

    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Text(
              '${t.search.result} · $_keyword',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 0.56,
            ),
            delegate: SliverChildBuilderDelegate((context, i) {
              final card = _items[i];
              return VideoCardTile(
                card: card,
                config: config,
                onTap: () => context.router.pushPath('/detail/${card.id}'),
              );
            }, childCount: _items.length),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(child: _footer(t)),
          ),
        ),
      ],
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

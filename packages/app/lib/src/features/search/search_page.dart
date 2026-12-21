import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 搜索页：AppBar 内搜索框，未搜索时展示最近搜索，搜索后 3 列网格分页加载。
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

  String _keyword = '';
  List<String> _recent = const [];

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

  @override
  void initState() {
    super.initState();
    _recent = _cache.recentSearches();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _controller.dispose();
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
    return Scaffold(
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
          ),
          onSubmitted: _submit,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: t.search.result,
            onPressed: () => _submit(_controller.text),
          ),
        ],
      ),
      body: _keyword.isEmpty ? _buildRecent(t) : _buildResult(t),
    );
  }

  Widget _buildRecent(Translations t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.search.recent,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (_recent.isNotEmpty)
              TextButton(
                onPressed: _clearRecent,
                child: Text(t.search.clear),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recent.isEmpty)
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
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recent
                .map(
                  (k) => InputChip(
                    label: Text(k),
                    onPressed: () => _submit(k),
                    onDeleted: () => _removeRecent(k),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    visualDensity: VisualDensity.compact,
                  ),
                )
                .toList(),
          ),
      ],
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
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final card = _items[i];
                return VideoCardTile(
                  card: card,
                  config: config,
                  onTap: () => context.router.pushPath('/detail/${card.id}'),
                );
              },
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

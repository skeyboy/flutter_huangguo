import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';
import '../../widgets/video_card.dart';

/// 推荐信息流：优先 /api/feed/recommend，失败由 Repository 回退到首页推荐。
@RoutePage()
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final _scroll = ScrollController();
  final _cards = <VideoCard>[];
  final _seen = <String>{};

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  String? _error;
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
    if (_scroll.position.maxScrollExtent - _scroll.position.pixels <= 320) {
      _loadMore();
    }
  }

  int _append(List<VideoCard> list) {
    var added = 0;
    for (final card in list) {
      if (_seen.add(card.id)) {
        _cards.add(card);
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
      _cards.clear();
      _seen.clear();
      _page = 1;
      _hasNext = true;
    });
    try {
      final res = await _repo.feed(1);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page <= 0 ? 1 : res.page;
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
    if (_loading || _loadingMore || !_hasNext || _moreError) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _repo.feed(next);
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

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.mine.feed)),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading) return const LoadingView();
    if (_error != null && _cards.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_cards.isEmpty) return const EmptyView();
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      children: [
        VideoGrid(
          cards: _cards,
          config: GetIt.I<HgRuntimeConfig>(),
          onTap: (card) => context.router.pushPath('/detail/${card.id}'),
        ),
        const SizedBox(height: 12),
        Center(child: _footer(t)),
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

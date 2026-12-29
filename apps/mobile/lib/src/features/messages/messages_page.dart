import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';

/// 站内消息页：分页虚拟列表；未登录（AuthFailure）时展示友好占位。
@RoutePage()
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _items = <MessageItem>[];
  final _seenIds = <int>{};

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  bool _needLogin = false;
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
    final pos = _scroll.position;
    if (pos.maxScrollExtent - pos.pixels <= 320) {
      _loadMore();
    }
  }

  int _append(List<MessageItem> list) {
    var added = 0;
    for (final m in list) {
      if (_seenIds.add(m.id)) {
        _items.add(m);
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
      _needLogin = false;
      _error = null;
      _items.clear();
      _seenIds.clear();
      _page = 1;
      _hasNext = true;
    });
    try {
      final res = await _repo.messages(1);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page <= 0 ? 1 : res.page;
        _hasNext =
            added > 0 && (res.hasNext || res.items.length >= _pageSize);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        if (e is AuthFailure) {
          _needLogin = true;
        } else {
          _error = e.toString();
        }
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext || _needLogin) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _repo.messages(next);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext =
            added > 0 && (res.hasNext || res.items.length >= _pageSize);
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        if (e is AuthFailure && _items.isEmpty) {
          _needLogin = true;
        } else {
          _moreError = true;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.discover.messages)),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading) {
      return const LoadingView();
    }
    if (_needLogin) {
      return _LoginPlaceholder(
        onBack: () {
          context.router.maybePop();
        },
      );
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) {
      return const EmptyView();
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: _items.length + 1,
      itemBuilder: (context, i) {
        if (i == _items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(child: _footer(t)),
          );
        }
        return _MessageTile(item: _items[i]);
      },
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

class _LoginPlaceholder extends StatelessWidget {
  const _LoginPlaceholder({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline,
              size: 56,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            const Text(
              '登录后查看消息',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '登录后即可查看站内通知与互动消息',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('返回'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.item});

  final MessageItem item;

  String _shortTime(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return '';
    return s.length > 16 ? s.substring(0, 16) : s;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unread = !(item.read ?? false);
    final title = (item.title ?? '').trim();
    final content = (item.content ?? '').trim();
    final time = _shortTime(item.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unread ? scheme.primary : Colors.transparent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title.isEmpty
                                ? Translations.of(context).discover.messages
                                : title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight:
                                  unread ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (time.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              time,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (content.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        content,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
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

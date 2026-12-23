import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../providers/auth_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';

/// 我的内容列表：history / collect / like / follow（参考项目 pages/my-list）
@RoutePage()
class MyListPage extends ConsumerStatefulWidget {
  const MyListPage({
    super.key,
    @PathParam('type') required this.type,
  });

  final String type;

  @override
  ConsumerState<MyListPage> createState() => _MyListPageState();
}

class _MyListPageState extends ConsumerState<MyListPage> {
  final _scroll = ScrollController();
  final _items = <dynamic>[];
  final _keys = <Object>{};

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _needLogin = false;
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

  String _title(Translations t) => switch (widget.type) {
        'collect' => t.myList.collect,
        'like' => t.myList.like,
        'follow' => t.myList.follow,
        _ => t.myList.history,
      };

  Future<Paged<dynamic>> _fetch(int page) => switch (widget.type) {
        'collect' => _repo.myCollects(page),
        'like' => _repo.myLikes(page),
        'follow' => _repo.myFollows(page),
        _ => _repo.myHistory(page),
      };

  Object _keyOf(dynamic item) => switch (item) {
        HistoryItem() => 'h${item.id}',
        VideoCard() => 'v${item.id}',
        FollowUser() => 'f${item.id}',
        _ => item.hashCode,
      };

  int _append(List<dynamic> list) {
    var added = 0;
    for (final item in list) {
      if (_keys.add(_keyOf(item))) {
        _items.add(item);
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
      _keys.clear();
      _page = 1;
      _hasNext = true;
    });
    final auth = ref.read(authProvider).value;
    if (auth != null && !auth.loggedIn) {
      setState(() {
        _loading = false;
        _needLogin = true;
      });
      return;
    }
    try {
      final res = await _fetch(1);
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
        _needLogin = e is AuthFailure;
        _error = _needLogin ? null : e.toString();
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
      final res = await _fetch(next);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext = added > 0 && res.hasNext;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        if (e is AuthFailure) {
          _needLogin = true;
        } else {
          _moreError = true;
        }
      });
    }
  }

  Color _avatarColor(String raw) {
    if (raw.startsWith('#') && raw.length == 7) {
      final value = int.tryParse(raw.substring(1), radix: 16);
      if (value != null) return Color(0xFF000000 | value);
    }
    return const Color(0xFF8C8C8C);
  }

  void _open(dynamic item) {
    final id = switch (item) {
      HistoryItem() => item.videoId,
      VideoCard() => item.id,
      _ => null,
    };
    if (id != null && id.isNotEmpty && id != '0') {
      context.router.pushPath('/detail/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_title(t))),
      body: _buildBody(t),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading) return const LoadingView();
    if (_needLogin) {
      return _LoginPlaceholder(
        onLogin: () => context.router.push(const LoginRoute()),
        onBack: () => context.router.maybePop(),
      );
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) return const EmptyView();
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
        return _RowTile(
          item: _items[i],
          config: GetIt.I<HgRuntimeConfig>(),
          avatarColor: _avatarColor,
          onTap: () => _open(_items[i]),
        );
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

class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.item,
    required this.config,
    required this.avatarColor,
    required this.onTap,
  });

  final dynamic item;
  final HgRuntimeConfig config;
  final Color Function(String) avatarColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final String title;
    final String sub;
    final String cover;
    final String? colorHex;
    final bool tappable;

    if (item is HistoryItem) {
      title = item.title?.trim().isNotEmpty == true
          ? item.title!
          : (item.videoId ?? '');
      sub = '${t.myList.watchedPrefix}${item.lastEp ?? 1}'
          '${t.myList.episodeSuffix}'
          '${item.categoryName == null ? '' : ' · ${item.categoryName}'}';
      cover = config.resolveCover(item.cover ?? '');
      colorHex = null;
      tappable = (item.videoId ?? '').isNotEmpty;
    } else if (item is VideoCard) {
      title = item.title.trim().isNotEmpty ? item.title : item.id;
      sub = '${item.episodeCount ?? 0}${t.myList.episodeSuffix}'
          ' · ${t.myList.score} ${(item.score ?? 0).toStringAsFixed(1)}';
      cover = config.resolveCover(item.cover ?? item.image ?? '');
      colorHex = null;
      tappable = true;
    } else if (item is FollowUser) {
      title = item.nickname?.trim().isNotEmpty == true
          ? item.nickname!
          : t.myList.author;
      sub = item.sign?.trim().isNotEmpty == true
          ? item.sign!
          : t.myList.author;
      cover = config.resolveCover(item.avatar ?? '');
      colorHex = item.avatarColor;
      tappable = false;
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: tappable ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: colorHex == null
                      ? BorderRadius.circular(8)
                      : BorderRadius.circular(28),
                  child: cover.isEmpty
                      ? Container(
                          width: 56,
                          height: colorHex == null ? 72 : 56,
                          color: avatarColor(colorHex ?? ''),
                          alignment: Alignment.center,
                          child: Text(
                            title.isEmpty ? '?' : title.substring(0, 1),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                          ),
                        )
                      : SizedBox(
                          width: 56,
                          height: colorHex == null ? 72 : 56,
                          child: CoverImage(
                            url: cover,
                            placeholderColor: avatarColor(colorHex ?? ''),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12, color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (tappable)
                  Icon(Icons.chevron_right,
                      size: 18, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginPlaceholder extends StatelessWidget {
  const _LoginPlaceholder({required this.onLogin, required this.onBack});

  final VoidCallback onLogin;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline,
                size: 56, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(t.myList.needLogin,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(t.myList.loginHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(onPressed: onBack, child: Text(t.myList.back)),
                const SizedBox(width: 12),
                FilledButton(onPressed: onLogin, child: Text(t.myList.goLogin)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

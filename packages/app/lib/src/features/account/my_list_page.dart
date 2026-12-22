import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';

/// 我的列表：历史 / 收藏 / 点赞 / 关注（对齐参考项目 pages/my-list）
@RoutePage()
class MyListPage extends StatefulWidget {
  const MyListPage({super.key, @PathParam('type') required this.type});

  final String type;

  @override
  State<MyListPage> createState() => _MyListPageState();
}

class _MyListPageState extends State<MyListPage> {
  final _scroll = ScrollController();
  final _items = <dynamic>[];
  final _seen = <Object>{};

  int _page = 1;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _needLogin = false;
  Object? _error;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();
  HgRuntimeConfig get _config => GetIt.I<HgRuntimeConfig>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(1);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.maxScrollExtent - _scroll.position.pixels < 320) {
      _load(_page + 1);
    }
  }

  Future<Paged<dynamic>> _fetch(int page) async {
    switch (widget.type) {
      case 'collect':
        return _repo.myCollects(page);
      case 'like':
        return _repo.myLikes(page);
      case 'follow':
        return _repo.myFollows(page);
      default:
        return _repo.myHistory(page);
    }
  }

  Future<void> _load(int page) async {
    if (page > 1 && (_loading || _loadingMore || !_hasMore)) return;
    if (page == 1) {
      setState(() {
        _loading = true;
        _error = null;
        _needLogin = false;
        _items.clear();
        _seen.clear();
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final res = await _fetch(page);
      if (!mounted) return;
      for (final item in res.items) {
        final key = _keyOf(item);
        if (_seen.add(key)) _items.add(item);
      }
      setState(() {
        _page = page;
        _hasMore = res.hasNext || res.items.length >= 20;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (e is AuthFailure) {
          _needLogin = true;
        } else if (page == 1) {
          _error = e;
        }
      });
    }
  }

  Object _keyOf(dynamic item) => switch (item) {
    HistoryItem(:final id) => 'h_$id',
    VideoCard(:final id) => 'v_$id',
    FollowUser(:final id) => 'f_$id',
    _ => item.hashCode,
  };

  String _title(Translations t) => switch (widget.type) {
    'collect' => t.mine.favorites,
    'like' => t.mine.likes,
    'follow' => t.mine.follows,
    _ => t.mine.history,
  };

  void _openDetail(String id) {
    if (id.isEmpty) return;
    unawaited(context.router.pushPath('/detail/$id'));
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_title(t))),
      body: _body(t),
    );
  }

  Widget _body(Translations t) {
    if (_loading) return const LoadingView();
    if (_needLogin) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 12),
              Text(t.account.needLogin),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => unawaited(context.router.pushPath('/login')),
                child: Text(t.mine.login),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error.toString(), onRetry: () => _load(1));
    }
    if (_items.isEmpty) return const EmptyView();
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: _items.length + 1,
      itemBuilder: (context, i) {
        if (i == _items.length) return _footer(t);
        return _tile(_items[i]);
      },
    );
  }

  Widget _footer(Translations t) {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_hasMore) {
      return TextButton(
        onPressed: () => _load(_page + 1),
        child: Text(t.common.loadMore),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Text(
          t.common.noMore,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _tile(dynamic item) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            final videoId = switch (item) {
              HistoryItem(:final videoId) => videoId,
              VideoCard(:final id) => id,
              _ => null,
            };
            if (videoId != null) _openDetail(videoId);
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 66,
                    height: 88,
                    child: _avatarOrCover(item),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (item) {
                          HistoryItem(:final title) => title ?? '',
                          VideoCard(:final title) => title,
                          FollowUser(:final nickname) => nickname ?? '',
                          _ => '',
                        },
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        switch (item) {
                          HistoryItem(:final lastEp) =>
                            lastEp != null ? '第 $lastEp 集' : '',
                          VideoCard(:final episodeCount) =>
                            episodeCount != null && episodeCount > 0
                                ? '$episodeCount 集'
                                : '',
                          FollowUser(:final sign) => sign ?? '',
                          _ => '',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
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

  Widget _avatarOrCover(dynamic item) {
    final url = switch (item) {
      HistoryItem(:final cover) => cover,
      VideoCard(:final cover) => cover,
      FollowUser(:final avatar) => avatar,
      _ => null,
    };
    if (url == null || url.isEmpty) {
      return Container(
        color: Colors.grey.shade300,
        child: const Icon(Icons.image),
      );
    }
    return CoverImage(url: _config.resolveCover(url), fit: BoxFit.cover);
  }
}

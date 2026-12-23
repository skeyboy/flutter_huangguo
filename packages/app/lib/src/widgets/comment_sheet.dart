import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../providers/auth_provider.dart';
import '../router/app_router.dart';
import 'common.dart';
import 'interaction_bar.dart';

/// 新增评论文案（国际化 key 由主 Agent 统一补充）
const String kCommentTitle = '评论';
const String kCommentHint = '说点什么吧…';
const String kCommentSend = '发送';
const String kCommentReply = '回复';
const String kCommentPosted = '评论发表成功';
const String kCommentPostFailed = '评论发表失败，请稍后重试';
const String kCommentLoginTitle = '登录后参与评论';
const String kCommentLoginHint = '登录后即可发表评论';

/// 打开评论底部弹窗（详情页 / 播放页共用）。
Future<void> showCommentSheet(
  BuildContext context, {
  required String videoId,
  int? ep,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    barrierColor: Colors.black54,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.82,
      child: CommentSheet(videoId: videoId, ep: ep),
    ),
  );
}

/// 评论底部弹窗：分页加载、下拉刷新 / 加载更多、发表评论、回复引用。
class CommentSheet extends ConsumerStatefulWidget {
  const CommentSheet({super.key, required this.videoId, this.ep});

  final String videoId;
  final int? ep;

  @override
  ConsumerState<CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends ConsumerState<CommentSheet> {
  static const int _pageSize = 20;

  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _items = <CommentItem>[];
  final _keys = <String>{};

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  bool _needLogin = false;
  bool _posting = false;
  String? _error;
  int _seq = 0;

  /// 当前回复目标（点击「回复」后引用）
  CommentItem? _replyTarget;

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();
  HgRuntimeConfig get _config => GetIt.I<HgRuntimeConfig>();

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
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    if (pos.maxScrollExtent - pos.pixels <= 240) {
      _loadMore();
    }
  }

  Map<String, dynamic> _jsonOf(CommentItem item) {
    try {
      return item.toJson();
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  /// 兼容实际模型字段命名差异，统一从 toJson() 容错读取
  String _textOf(CommentItem item) {
    final j = _jsonOf(item);
    return _str(j, const ['content', 'text', 'body']);
  }

  String _idOf(CommentItem item, int index) {
    final j = _jsonOf(item);
    final id = _str(j, const ['id', 'comment_id']);
    if (id.isNotEmpty) return id;
    return '${_userNameOf(item)}-${_createdAtOf(item)}-$index';
  }

  String _userNameOf(CommentItem item) {
    final j = _jsonOf(item);
    final user = j['user'];
    if (user is Map) {
      final nested = _str(Map<String, dynamic>.from(user), const [
        'nickname',
        'name',
        'user_name',
        'userName',
      ]);
      if (nested.isNotEmpty) return nested;
    }
    return _str(j, const [
      'user_name',
      'userName',
      'nickname',
      'name',
      'author_name',
    ], '用户');
  }

  String _avatarOf(CommentItem item) {
    final j = _jsonOf(item);
    final user = j['user'];
    if (user is Map) {
      final nested = _str(Map<String, dynamic>.from(user), const ['avatar']);
      if (nested.isNotEmpty) return nested;
    }
    return _str(j, const ['avatar', 'user_avatar', 'author_avatar']);
  }

  String _createdAtOf(CommentItem item) {
    final j = _jsonOf(item);
    final raw = _str(j, const ['created_at', 'createdAt', 'time', 'created']);
    return raw.length > 16 ? raw.substring(0, 16) : raw;
  }

  int _likesOf(CommentItem item) {
    final j = _jsonOf(item);
    return _int(j, const ['likes', 'like', 'like_count', 'likeCount']);
  }

  String _replyLabelOf(CommentItem item) {
    final j = _jsonOf(item);
    var label = _str(j, const [
      'reply_to_name',
      'reply_user_name',
      'reply_to_user',
      'replyToName',
      'reply_to',
    ]);
    // reply_to 有时是评论 id，纯数字时不作为展示名
    if (int.tryParse(label) != null) return '';
    return label;
  }

  String _str(
    Map<String, dynamic> j,
    List<String> keys, [
    String fallback = '',
  ]) {
    for (final key in keys) {
      final v = j[key];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s != 'null') return s;
      }
    }
    return fallback;
  }

  int _int(Map<String, dynamic> j, List<String> keys) {
    for (final key in keys) {
      final v = j[key];
      if (v is num) return v.toInt();
      if (v is String) {
        final parsed = int.tryParse(v.trim());
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  int _append(List<CommentItem> list) {
    var added = 0;
    for (var i = 0; i < list.length; i++) {
      final key = _idOf(list[i], i);
      if (_keys.add(key)) {
        _items.add(list[i]);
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
    try {
      final res = await _repo.comments(widget.videoId, 1, size: _pageSize);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page <= 0 ? 1 : res.page;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= _pageSize);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      final needLogin =
          e is AuthFailure || (e is AppFailure && e.statusCode == 401);
      if (needLogin) {
        ref.invalidate(authProvider);
      }
      setState(() {
        _needLogin = needLogin;
        _error = needLogin ? null : e.toString();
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
      final res = await _repo.comments(widget.videoId, next, size: _pageSize);
      if (!mounted || seq != _seq) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= _pageSize);
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _loadingMore = false;
        _moreError = true;
      });
    }
  }

  void _startReply(CommentItem item) {
    setState(() => _replyTarget = item);
    _focus.requestFocus();
  }

  Future<void> _submit() async {
    if (_posting) return;
    final content = _input.text.trim();
    if (content.isEmpty) return;
    if (!ensureInteractionLogin(context, ref)) return;
    final target = _replyTarget;
    final replyTo = target == null ? null : _idOf(target, -1);
    setState(() => _posting = true);
    _focus.unfocus();
    try {
      await _repo.postComment(
        widget.videoId,
        content,
        ep: widget.ep,
        replyTo: replyTo,
      );
      if (!mounted) return;
      _input.clear();
      setState(() => _replyTarget = null);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(kCommentPosted),
          duration: Duration(seconds: 2),
        ),
      );
      await _loadFirst();
    } catch (e) {
      if (!mounted) return;
      final isAuth =
          e is AuthFailure || (e is AppFailure && e.statusCode == 401);
      if (isAuth) {
        showInteractionError(context, ref, e);
      } else {
        final detail = e is AppFailure ? e.message : '';
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              detail.isNotEmpty
                  ? '${kCommentPostFailed}($detail)'
                  : kCommentPostFailed,
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    // 登录态变化时重建（登录后可以立即发表评论）
    ref.watch(authProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(t),
          Expanded(child: _buildBody(t)),
          _buildComposer(t),
        ],
      ),
    );
  }

  Widget _buildHeader(Translations t) {
    final total = _items.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Text(
                '$kCommentTitle${total > 0 ? ' ($total)' : ''}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading && _items.isEmpty) return const LoadingView();
    if (_needLogin) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              const Text(
                kCommentLoginTitle,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                kCommentLoginHint,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => context.router.push(const LoginRoute()),
                icon: const Icon(Icons.login, size: 18),
                label: Text(t.mine.login),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error, onRetry: _loadFirst);
    }
    if (_items.isEmpty) return const EmptyView();

    return RefreshIndicator(
      onRefresh: _loadFirst,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(child: _footer(t)),
            );
          }
          return _CommentTile(
            config: _config,
            name: _userNameOf(_items[i]),
            avatar: _avatarOf(_items[i]),
            text: _textOf(_items[i]),
            createdAt: _createdAtOf(_items[i]),
            likes: _likesOf(_items[i]),
            replyLabel: _replyLabelOf(_items[i]),
            onReply: () => _startReply(_items[i]),
          );
        },
      ),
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

  Widget _buildComposer(Translations t) {
    final target = _replyTarget;
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (target != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$kCommentReply @${_userNameOf(target)}：${_textOf(target)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: scheme.primary),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () => setState(() => _replyTarget = null),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: kCommentHint,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _posting ? null : _submit,
                  child: _posting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(kCommentSend),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.config,
    required this.name,
    required this.avatar,
    required this.text,
    required this.createdAt,
    required this.likes,
    required this.replyLabel,
    required this.onReply,
  });

  final HgRuntimeConfig config;
  final String name;
  final String avatar;
  final String text;
  final String createdAt;
  final int likes;
  final String replyLabel;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolved = config.resolveCover(avatar);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: resolved.isEmpty
                ? Container(
                    width: 36,
                    height: 36,
                    color: scheme.primaryContainer,
                    alignment: Alignment.center,
                    child: Text(
                      name.isEmpty ? '?' : name.substring(0, 1),
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : SizedBox(
                    width: 36,
                    height: 36,
                    child: CoverImage(url: resolved),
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
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (createdAt.isNotEmpty)
                      Text(
                        createdAt,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (replyLabel.isNotEmpty) ...[
                  Text(
                    '$kCommentReply @$replyLabel',
                    style: TextStyle(fontSize: 12, color: scheme.primary),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(text, style: const TextStyle(fontSize: 14, height: 1.4)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (likes > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.thumb_up_outlined,
                              size: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$likes',
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onReply,
                      child: Text(
                        kCommentReply,
                        style: TextStyle(fontSize: 12, color: scheme.primary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

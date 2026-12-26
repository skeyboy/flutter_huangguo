import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../providers/auth_provider.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import 'common.dart';
import 'cover_provider.dart';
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

/// 打开评论底部弹窗（详情页 / 播放页 / 图文详情页共用）。
Future<void> showCommentSheet(
  BuildContext context, {
  required String videoId,
  int? ep,
  InteractionTarget target = InteractionTarget.video,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    barrierColor: Colors.black45,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: (_) => CommentSheet(videoId: videoId, ep: ep, target: target),
  );
}

/// 评论底部弹窗：分页加载、下拉刷新 / 加载更多、发表评论、回复引用。
class CommentSheet extends ConsumerStatefulWidget {
  const CommentSheet({
    super.key,
    required this.videoId,
    this.ep,
    this.target = InteractionTarget.video,
  });

  /// 评论所属资源 ID（视频 ID 或图文 ID）
  final String videoId;
  final int? ep;
  final InteractionTarget target;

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

  /// 信息流/播放器预取的评论首页缓存；未注册时（如独立测试）退回直连接口。
  FeedPrefetcher? get _feed =>
      GetIt.I.isRegistered<FeedPrefetcher>() ? GetIt.I<FeedPrefetcher>() : null;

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

  /// 评论接口可能在顶层或嵌套 user/author 对象中给出头像、昵称与用户 ID，
  /// 这里统一做宽松解析（CommentItem.fromJson 已归一部分字段，仍需兼容别名）。
  static const List<String> _avatarKeys = [
    'avatar',
    'avatar_url',
    'avatarUrl',
    'user_avatar',
    'userAvatar',
    'author_avatar',
    'authorAvatar',
    'head_img',
    'headImg',
    'headimgurl',
    'face',
    'profile_image',
    'profileImage',
    'portrait',
  ];

  static const List<String> _nestedUserKeys = [
    'user',
    'author',
    'from_user',
    'comment_user',
    'member',
  ];

  Map<String, dynamic> _nestedUserOf(Map<String, dynamic> j) {
    final merged = <String, dynamic>{};
    for (final key in _nestedUserKeys) {
      final v = j[key];
      if (v is Map) merged.addAll(Map<String, dynamic>.from(v));
    }
    return merged;
  }

  /// 从字符串或 `{url/path/src}` 形式的头像值中提取可用地址
  String _urlText(dynamic v) {
    if (v is Map) {
      final m = Map<String, dynamic>.from(v);
      return _str(m, const ['url', 'path', 'src', 'avatar', 'avatar_url']);
    }
    if (v == null) return '';
    final s = v.toString().trim();
    return (s.isEmpty || s == 'null') ? '' : s;
  }

  String _userNameOf(CommentItem item) {
    final j = _jsonOf(item);
    final nested = _nestedUserOf(j);
    final nestedName = _str(nested, const [
      'nickname',
      'name',
      'user_name',
      'userName',
      'username',
    ]);
    if (nestedName.isNotEmpty) return nestedName;
    return _str(j, const [
      'user_name',
      'userName',
      'nickname',
      'name',
      'username',
      'author_name',
    ], '用户');
  }

  String _avatarOf(CommentItem item) {
    final direct = _urlText(item.avatar);
    if (direct.isNotEmpty) return direct;
    final j = _jsonOf(item);
    final nested = _nestedUserOf(j);
    for (final key in _avatarKeys) {
      final v = _urlText(nested[key]);
      if (v.isNotEmpty) return v;
    }
    for (final key in _avatarKeys) {
      final v = _urlText(j[key]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  /// 站点评论的 avatar 常为空，但会返回 avatar_color 用于首字母头像着色
  String _avatarColorOf(CommentItem item) {
    final j = _jsonOf(item);
    final direct = _str(j, const ['avatar_color', 'avatarColor']);
    if (direct.isNotEmpty) return direct;
    return _str(_nestedUserOf(j), const ['avatar_color', 'avatarColor']);
  }

  int? _userIdOf(CommentItem item) {
    final id = item.userId;
    if (id != null && id > 0) return id;
    final j = _jsonOf(item);
    final nested = _nestedUserOf(j);
    for (final source in [j, nested]) {
      final value = _int(source, const [
        'user_id',
        'userId',
        'uid',
        'author_id',
        'authorId',
      ]);
      if (value > 0) return value;
    }
    final nestedId = _int(nested, const ['id']);
    return nestedId > 0 ? nestedId : null;
  }

  String _createdAtOf(CommentItem item) {
    final j = _jsonOf(item);
    final raw = _str(j, const ['created_at', 'createdAt', 'time', 'created']);
    // "2026-12-24 18:35:40" → "12-24 18:35"，列表更紧凑
    if (raw.length >= 16 && raw[4] == '-') return raw.substring(5, 16);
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

  void _applyFirstPage(Paged<CommentItem> res) {
    final added = _append(res.items);
    setState(() {
      _page = res.page <= 0 ? 1 : res.page;
      _hasNext = added > 0 && (res.hasNext || res.items.length >= _pageSize);
      _loading = false;
      _loadingMore = false;
      _moreError = false;
      _needLogin = false;
      _error = null;
    });
  }

  /// 加载首页评论。
  ///
  /// [force] 为 false 且命中 [FeedPrefetcher] 预取缓存时直接展示缓存，避免
  /// 打开弹窗先转圈；下拉刷新/发表评论后传 true 跳过缓存并拉取最新数据。
  Future<void> _loadFirst({bool force = false}) async {
    final seq = ++_seq;
    final feed = widget.target == InteractionTarget.post ? null : _feed;
    final cached = force ? null : feed?.cachedComments(widget.videoId);
    if (cached != null) {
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
      if (mounted && seq == _seq) _applyFirstPage(cached);
      return;
    }
    if (force) feed?.invalidateComments(widget.videoId);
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
      final res = await (feed != null
          ? feed.commentsFor(widget.videoId, page: 1, size: _pageSize)
          : _loadCommentsPage(1));
      if (!mounted || seq != _seq) return;
      _applyFirstPage(res);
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

  Future<Paged<CommentItem>> _loadCommentsPage(int page) =>
      widget.target == InteractionTarget.post
          ? _repo.postComments(widget.videoId, page, size: _pageSize)
          : _repo.comments(widget.videoId, page, size: _pageSize);

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext || _needLogin) return;
    final seq = _seq;
    final next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    try {
      final res = await _loadCommentsPage(next);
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
      if (widget.target == InteractionTarget.post) {
        await _repo.postCommentOnPost(
          widget.videoId,
          content,
          replyTo: replyTo,
        );
      } else {
        await _repo.postComment(
          widget.videoId,
          content,
          ep: widget.ep,
          replyTo: replyTo,
        );
      }
      if (!mounted) return;
      _input.clear();
      setState(() => _replyTarget = null);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(kCommentPosted),
          duration: Duration(seconds: 2),
        ),
      );
      await _loadFirst(force: true);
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

  void _openAuthor(int userId) {
    // 先收起底部弹窗，再在根路由上打开作者主页，
    // 避免作者页被仍处于打开状态的弹窗遮挡。
    final router = context.router;
    Navigator.of(context).pop();
    router.push(AuthorRoute(id: '$userId'));
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    // 登录态变化时重建（登录后可以立即发表评论）
    ref.watch(authProvider);
    final view = MediaQuery.of(context);
    final keyboard = view.viewInsets.bottom;
    final safe = view.padding.top + view.padding.bottom;
    // 含 SafeArea 与键盘在内，弹层总体约 58% 屏高，露出更多底层视频；
    // 键盘弹出时收窄上限，保证输入框与评论列表仍可用
    final keyboardLimit = (view.size.height - keyboard - safe - 48).clamp(
      180.0,
      double.infinity,
    );
    final maxHeight = (view.size.height * 0.58 - safe).clamp(
      180.0,
      keyboardLimit,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Expanded(child: _buildBody(t)),
            _buildComposer(t),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final total = _items.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 6),
        Container(
          width: 32,
          height: 3,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
          child: Row(
            children: [
              Text(
                '$kCommentTitle${total > 0 ? ' ($total)' : ''}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.close, size: 20),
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
      return ErrorView(message: _error, onRetry: () => _loadFirst(force: true));
    }
    if (_items.isEmpty) return const EmptyView();

    return RefreshIndicator(
      onRefresh: () => _loadFirst(force: true),
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(child: _footer(t)),
            );
          }
          final item = _items[i];
          final userId = _userIdOf(item);
          return _CommentTile(
            config: _config,
            name: _userNameOf(item),
            avatar: _avatarOf(item),
            avatarColor: _avatarColorOf(item),
            text: _textOf(item),
            createdAt: _createdAtOf(item),
            likes: _likesOf(item),
            replyLabel: _replyLabelOf(item),
            onReply: () => _startReply(item),
            onAuthorTap: userId == null ? null : () => _openAuthor(userId),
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
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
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
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(56, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
    required this.avatarColor,
    required this.text,
    required this.createdAt,
    required this.likes,
    required this.replyLabel,
    required this.onReply,
    this.onAuthorTap,
  });

  final HgRuntimeConfig config;
  final String name;
  final String avatar;
  final String avatarColor;
  final String text;
  final String createdAt;
  final int likes;
  final String replyLabel;
  final VoidCallback onReply;
  final VoidCallback? onAuthorTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolved = config.resolveCover(avatar);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommentAvatar(
            url: resolved,
            name: name,
            color: _parseAvatarColor(avatarColor),
            onTap: onAuthorTap,
          ),
          const SizedBox(width: 8),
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
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          createdAt,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                if (replyLabel.isNotEmpty) ...[
                  Text(
                    '$kCommentReply @$replyLabel',
                    style: TextStyle(fontSize: 12, color: scheme.primary),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  text,
                  style: const TextStyle(fontSize: 13.5, height: 1.35),
                ),
                const SizedBox(height: 2),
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

Color? _parseAvatarColor(String raw) {
  final s = raw.trim().replaceFirst('#', '');
  if (s.length != 6) return null;
  final value = int.tryParse(s, radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}

/// 评论头像：优先经 [HgCoverStore] / [CoverImage] 解密缓存加载；
/// 无地址或加载失败时优雅降级为站点 avatar_color 着色的首字母占位。
class _CommentAvatar extends StatefulWidget {
  const _CommentAvatar({
    required this.url,
    required this.name,
    required this.color,
    required this.onTap,
  });

  final String url;
  final String name;
  final Color? color;
  final VoidCallback? onTap;

  @override
  State<_CommentAvatar> createState() => _CommentAvatarState();
}

class _CommentAvatarState extends State<_CommentAvatar> {
  static const double _size = 34;

  String? _readyUrl;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant _CommentAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _readyUrl = null;
      _attempt = 0;
      _prepare();
    }
  }

  Future<void> _prepare() async {
    final url = widget.url;
    if (url.isEmpty || _readyUrl == url) return;
    try {
      await HgCoverStore.cachedFile(url);
      if (!mounted || widget.url != url) return;
      setState(() => _readyUrl = url);
    } catch (_) {
      if (!mounted || widget.url != url) return;
      // 剔除可能损坏的缓存，避免重试继续命中同一坏文件
      unawaited(HgCoverStore.invalidate(url));
      // 偶发网络抖动重试一次，仍失败则回退首字母占位
      if (_attempt < 1) {
        _attempt++;
        await Future<void>.delayed(const Duration(milliseconds: 400));
        if (mounted && widget.url == url) _prepare();
      } else if (_readyUrl != null) {
        setState(() => _readyUrl = null);
      }
    }
  }

  Widget _placeholder() {
    final scheme = Theme.of(context).colorScheme;
    final bg = widget.color ?? scheme.primaryContainer;
    final fg = widget.color != null ? Colors.white : scheme.onPrimaryContainer;
    final trimmed = widget.name.trim();
    return Container(
      color: bg,
      alignment: Alignment.center,
      child: Text(
        trimmed.isEmpty ? '?' : trimmed.substring(0, 1),
        style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = ClipOval(
      child: SizedBox(
        width: _size,
        height: _size,
        child: _readyUrl == widget.url && widget.url.isNotEmpty
            ? CoverImage(
                url: widget.url,
                memCacheWidth: 96,
                memCacheHeight: 96,
                placeholderColor: widget.color,
              )
            : _placeholder(),
      ),
    );
    final onTap = widget.onTap;
    if (onTap == null) return child;
    return Semantics(
      button: true,
      label: '查看 ${widget.name} 的主页',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: child,
      ),
    );
  }
}

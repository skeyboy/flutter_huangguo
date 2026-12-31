import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../widgets/common.dart';
import '../../widgets/desktop_shortcuts.dart';

/// 桌面评论弹窗的稳定测试标识。
class DesktopCommentKeys {
  DesktopCommentKeys._();

  static const dialog = ValueKey<String>('desktop_comment.dialog');
  static const input = ValueKey<String>('desktop_comment.input');
  static const send = ValueKey<String>('desktop_comment.send');
  static const empty = ValueKey<String>('desktop_comment.empty');
  static const error = ValueKey<String>('desktop_comment.error');
  static const loadMore = ValueKey<String>('desktop_comment.loadMore');
  static const retry = ValueKey<String>('desktop_comment.retry');
  static const close = ValueKey<String>('desktop_comment.close');
}

/// 打开桌面评论抽屉/弹窗（与移动端 comment_sheet 逻辑对齐）。
Future<void> showDesktopCommentDialog(
  BuildContext context, {
  required String videoId,
  int? ep,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => DesktopCommentDialog(videoId: videoId, ep: ep),
  );
}

class DesktopCommentDialog extends StatefulWidget {
  const DesktopCommentDialog({required this.videoId, this.ep, super.key});

  final String videoId;
  final int? ep;

  @override
  State<DesktopCommentDialog> createState() => _DesktopCommentDialogState();
}

class _DesktopCommentDialogState extends State<DesktopCommentDialog> {
  static const int _pageSize = 20;

  final _items = <CommentItem>[];
  final _keys = <String>{};
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _focus = FocusNode();

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _moreError = false;
  bool _posting = false;
  String? _error;
  CommentItem? _replyTarget;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirst());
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
    if (pos.maxScrollExtent - pos.pixels <= 160) _loadMore();
  }

  String _localized(String zh, String en) =>
      LocaleSettings.currentLocale == AppLocale.en ? en : zh;

  void _snack(String text) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  Map<String, dynamic> _jsonOf(CommentItem item) {
    try {
      return item.toJson();
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  String _textOf(CommentItem item) => item.body.trim().isEmpty
      ? (_jsonOf(item)['content']?.toString() ??
            _jsonOf(item)['text']?.toString() ??
            '')
      : item.body;

  String _idOf(CommentItem item, int index) {
    final j = _jsonOf(item);
    final raw = j['id'] ?? j['comment_id'];
    if (raw != null && raw.toString().isNotEmpty && raw.toString() != '0') {
      return raw.toString();
    }
    return '${_userOf(item)}-${item.createdAt ?? ''}-$index';
  }

  String _userOf(CommentItem item) {
    final name = item.displayUser.trim();
    if (name.isNotEmpty) return name;
    final j = _jsonOf(item);
    return (j['nickname'] ?? j['name'] ?? j['username'] ?? '用户').toString();
  }

  int _append(List<CommentItem> list) {
    var added = 0;
    for (var i = 0; i < list.length; i++) {
      if (_keys.add(_idOf(list[i], i + _items.length))) {
        _items.add(list[i]);
        added++;
      }
    }
    return added;
  }

  Future<Paged<CommentItem>> _loadPage(int page) async {
    final repo = tryGet<HuangguoRepository>();
    if (repo == null) {
      throw StateError('HuangguoRepository is not registered');
    }
    return repo.comments(widget.videoId, page, size: _pageSize);
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _moreError = false;
      _items.clear();
      _keys.clear();
      _page = 1;
      _hasNext = true;
    });
    try {
      final res = await _loadPage(1);
      if (!mounted) return;
      final added = _append(res.items);
      setState(() {
        _page = res.page <= 0 ? 1 : res.page;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= _pageSize);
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
    if (_loading || _loadingMore || !_hasNext || _moreError) return;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    final next = _page + 1;
    try {
      final res = await _loadPage(next);
      if (!mounted) return;
      final added = _append(res.items);
      setState(() {
        _page = next;
        _hasNext = added > 0 && (res.hasNext || res.items.length >= _pageSize);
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

  Future<void> _submit() async {
    if (_posting) return;
    final content = _input.text.trim();
    if (content.isEmpty) return;
    final repo = tryGet<HuangguoRepository>();
    if (repo == null) {
      _snack('HuangguoRepository is not registered');
      return;
    }
    final replyTo = _replyTarget == null ? null : _idOf(_replyTarget!, -1);
    setState(() => _posting = true);
    _focus.unfocus();
    try {
      await repo.postComment(
        widget.videoId,
        content,
        ep: widget.ep,
        replyTo: replyTo,
      );
      if (!mounted) return;
      _input.clear();
      setState(() => _replyTarget = null);
      _snack(_localized('评论发表成功', 'Comment posted'));
      await _loadFirst();
    } catch (e) {
      if (!mounted) return;
      _snack('${_localized('评论发表失败', 'Failed to post comment')}: $e');
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final view = MediaQuery.of(context);
    final height = (view.size.height * 0.72).clamp(320.0, 580.0);

    return Dialog(
      key: DesktopCommentKeys.dialog,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 520,
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${t.desktop.commentTitle}${_items.isNotEmpty ? ' (${_items.length})' : ''}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    key: DesktopCommentKeys.close,
                    tooltip: desktopCloseLabel(),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            Expanded(child: _buildBody(t)),
            _buildComposer(t, scheme),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(Translations t) {
    if (_loading && _items.isEmpty) return const LoadingView();
    if (_error != null && _items.isEmpty) {
      return KeyedSubtree(
        key: DesktopCommentKeys.error,
        child: ErrorView(message: _error, onRetry: () => _loadFirst()),
      );
    }
    if (_items.isEmpty) {
      return KeyedSubtree(
        key: DesktopCommentKeys.empty,
        child: EmptyView(message: t.desktop.commentEmpty),
      );
    }
    return ListView.builder(
      controller: _scroll,
      key: const ValueKey('desktop_comment.list'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      itemCount: _items.length + 1,
      itemBuilder: (context, index) {
        if (index == _items.length) return _footer(t);
        final item = _items[index];
        return _CommentRow(
          name: _userOf(item),
          text: _textOf(item),
          createdAt: item.createdAt ?? '',
          likes: item.likes ?? 0,
          onReply: () {
            setState(() => _replyTarget = item);
            _focus.requestFocus();
          },
        );
      },
    );
  }

  Widget _footer(Translations t) {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_moreError) {
      return Center(
        child: TextButton(
          key: DesktopCommentKeys.retry,
          onPressed: _loadMore,
          child: Text(t.common.retry),
        ),
      );
    }
    if (_hasNext) {
      return Center(
        child: TextButton(
          key: DesktopCommentKeys.loadMore,
          onPressed: _loadMore,
          child: Text(t.desktop.loadMore),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Text(t.desktop.noMore, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  Widget _buildComposer(Translations t, ColorScheme scheme) {
    final reply = _replyTarget;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (reply != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_localized('回复', 'Reply to')} @${_userOf(reply)}',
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
                    key: DesktopCommentKeys.input,
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: t.desktop.commentInputHint,
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  key: DesktopCommentKeys.send,
                  onPressed: _posting ? null : _submit,
                  child: _posting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(t.desktop.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.name,
    required this.text,
    required this.createdAt,
    required this.likes,
    required this.onReply,
  });

  final String name;
  final String text;
  final String createdAt;
  final int likes;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final replyLabel = LocaleSettings.currentLocale == AppLocale.en
        ? 'Reply'
        : '回复';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              name.trim().isEmpty ? '?' : name.trim().substring(0, 1),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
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
                const SizedBox(height: 3),
                Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (likes > 0) ...[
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
                      const SizedBox(width: 12),
                    ],
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onReply,
                      child: Text(
                        replyLabel,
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

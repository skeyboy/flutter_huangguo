import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';

import '../providers/auth_provider.dart';
import '../router/app_router.dart';

/// 新增互动文案（国际化 key 由主 Agent 统一补充）
const String kInteractionComments = '评论';
const String kInteractionRateHint = '评分';
const String kInteractionRated = '评分成功';

/// 未登录时提示并跳转登录页，返回是否已登录。
bool ensureInteractionLogin(
  BuildContext context,
  WidgetRef ref, [
  String? message,
]) {
  final auth = ref.read(authProvider).value;
  if (auth != null && auth.loggedIn) return true;
  final t = Translations.of(context);
  _showInteractionSnack(context, message ?? t.mine.pleaseLogin);
  context.router.push(const LoginRoute());
  return false;
}

/// 统一的互动失败提示：401 时同步刷新登录态并引导重新登录。
void showInteractionError(BuildContext context, WidgetRef ref, Object error) {
  final isAuth =
      error is AuthFailure || (error is AppFailure && error.statusCode == 401);
  if (isAuth) {
    ref.invalidate(authProvider);
    final t = Translations.of(context);
    _showInteractionSnack(context, t.myList.loginExpired);
    context.router.push(const LoginRoute());
    return;
  }
  final detail = error is AppFailure ? error.message : '';
  _showInteractionSnack(
    context,
    detail.isNotEmpty ? '操作失败：$detail' : '操作失败，请稍后重试',
  );
}

void _showInteractionSnack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
  );
}

/// 点赞 / 收藏 / 评分 / 评论入口条，状态乐观更新并在失败时回滚。
///
/// 详情页使用浅色完整形态；播放页使用 [dark] + [compact] 轻量形态。
class InteractionBar extends ConsumerStatefulWidget {
  const InteractionBar({
    super.key,
    required this.videoId,
    this.ep,
    this.initialLiked = false,
    this.initialCollected = false,
    this.initialMyScore = 0,
    this.likeCount,
    this.collectCount,
    this.averageScore,
    this.commentCount,
    this.dark = false,
    this.compact = false,
    this.showRating = true,
    this.onCommentTap,
    this.onAction,
  });

  final String videoId;
  final int? ep;
  final bool initialLiked;
  final bool initialCollected;

  /// 当前用户已评分（0 表示未评分）
  final double initialMyScore;
  final int? likeCount;
  final int? collectCount;
  final double? averageScore;
  final int? commentCount;

  /// 深色浮层风格（播放器控制栏）
  final bool dark;

  /// 仅显示图标（播放器控制栏）
  final bool compact;
  final bool showRating;
  final VoidCallback? onCommentTap;

  /// 任意操作后回调（播放器用于重置控制栏自动隐藏计时）
  final VoidCallback? onAction;

  @override
  ConsumerState<InteractionBar> createState() => _InteractionBarState();
}

class _InteractionBarState extends ConsumerState<InteractionBar> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  late bool _liked = widget.initialLiked;
  late bool _collected = widget.initialCollected;
  late double _myScore = widget.initialMyScore;
  bool _likeBusy = false;
  bool _collectBusy = false;
  bool _rateBusy = false;

  @override
  void didUpdateWidget(covariant InteractionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId || oldWidget.ep != widget.ep) {
      _liked = widget.initialLiked;
      _collected = widget.initialCollected;
      _myScore = widget.initialMyScore;
      _likeBusy = false;
      _collectBusy = false;
      _rateBusy = false;
    }
  }

  int? get _displayLikeCount {
    final base = widget.likeCount;
    if (base == null) return null;
    final delta = _liked == widget.initialLiked ? 0 : (_liked ? 1 : -1);
    final value = base + delta;
    return value < 0 ? 0 : value;
  }

  int? get _displayCollectCount {
    final base = widget.collectCount;
    if (base == null) return null;
    final delta = _collected == widget.initialCollected
        ? 0
        : (_collected ? 1 : -1);
    final value = base + delta;
    return value < 0 ? 0 : value;
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    // 未登录时引导登录，不发请求
    if (!ensureInteractionLogin(context, ref)) return;
    final prev = _liked;
    final next = !prev;
    setState(() {
      _liked = next;
      _likeBusy = true;
    });
    widget.onAction?.call();
    try {
      await _repo.setLike(widget.videoId, next, ep: widget.ep);
      if (!mounted) return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _liked = prev);
      showInteractionError(context, ref, e);
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  Future<void> _toggleCollect() async {
    if (_collectBusy) return;
    if (!ensureInteractionLogin(context, ref)) return;
    final prev = _collected;
    final next = !prev;
    setState(() {
      _collected = next;
      _collectBusy = true;
    });
    widget.onAction?.call();
    try {
      await _repo.setCollect(widget.videoId, next, ep: widget.ep);
      if (!mounted) return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _collected = prev);
      showInteractionError(context, ref, e);
    } finally {
      if (mounted) setState(() => _collectBusy = false);
    }
  }

  Future<void> _rate(double score) async {
    if (_rateBusy) return;
    if (!ensureInteractionLogin(context, ref)) return;
    final prev = _myScore;
    if (prev == score) return;
    setState(() {
      _myScore = score;
      _rateBusy = true;
    });
    widget.onAction?.call();
    try {
      await _repo.rate(widget.videoId, score);
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(kInteractionRated),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _myScore = prev);
      showInteractionError(context, ref, e);
    } finally {
      if (mounted) setState(() => _rateBusy = false);
    }
  }

  void _onCommentTap() {
    widget.onAction?.call();
    final tap = widget.onCommentTap;
    if (tap != null) {
      tap();
    } else {
      // 未提供回调时仅检查登录态
      ensureInteractionLogin(context, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    // 登录态变化时重建按钮样式
    ref.watch(authProvider);
    final foreground = widget.dark ? Colors.white : null;
    final inactive = widget.dark ? Colors.white70 : Colors.grey.shade600;
    final active = Theme.of(context).colorScheme.primary;

    final like = _ActionButton(
      icon: _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
      label: t.mine.like,
      count: _displayLikeCount,
      selected: _liked,
      compact: widget.compact,
      dark: widget.dark,
      color: _liked ? active : inactive,
      semanticLabel: t.mine.like,
      onTap: _toggleLike,
    );
    final collect = _ActionButton(
      icon: _collected ? Icons.bookmark : Icons.bookmark_border,
      label: t.mine.collect,
      count: _displayCollectCount,
      selected: _collected,
      compact: widget.compact,
      dark: widget.dark,
      color: _collected ? active : inactive,
      semanticLabel: t.mine.collect,
      onTap: _toggleCollect,
    );
    final comment = _ActionButton(
      icon: Icons.mode_comment_outlined,
      label: kInteractionComments,
      count: widget.commentCount,
      selected: false,
      compact: widget.compact,
      dark: widget.dark,
      color: foreground ?? inactive,
      semanticLabel: kInteractionComments,
      onTap: _onCommentTap,
    );

    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [like, collect, comment],
      );
    }

    return Wrap(
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        like,
        collect,
        comment,
        if (widget.showRating) ...[
          const SizedBox(width: 8),
          _RatingStars(
            score: _myScore,
            average: widget.averageScore,
            activeColor: Colors.amber,
            inactiveColor: inactive,
            onSelected: _rate,
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.compact,
    required this.dark,
    required this.color,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int? count;
  final bool selected;
  final bool compact;
  final bool dark;
  final Color color;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        tooltip: count == null
            ? semanticLabel
            : '$semanticLabel ${count! > 0 ? count : ''}'.trim(),
        icon: Icon(icon, size: 20, color: color),
        onPressed: onTap,
      );
    }
    final text = count == null || count! <= 0 ? label : '$label ${count!}';
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        backgroundColor: dark
            ? Colors.white10
            : (selected ? color.withValues(alpha: 0.1) : null),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: color),
      label: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({
    required this.score,
    required this.average,
    required this.activeColor,
    required this.inactiveColor,
    required this.onSelected,
  });

  final double score;
  final double? average;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${t.detail.score}:',
          style: TextStyle(fontSize: 12, color: inactiveColor),
        ),
        ...List.generate(5, (i) {
          final value = (i + 1).toDouble();
          final filled = value <= score;
          return IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
            tooltip: '$kInteractionRateHint ${value.toInt()}',
            icon: Icon(
              filled ? Icons.star : Icons.star_border,
              size: 18,
              color: filled ? activeColor : inactiveColor,
            ),
            onPressed: () => onSelected(value),
          );
        }),
        if (average != null && average! > 0)
          Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Text(
              average!.toStringAsFixed(1),
              style: TextStyle(fontSize: 12, color: inactiveColor),
            ),
          ),
      ],
    );
  }
}

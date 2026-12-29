import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';

import '../providers/auth_provider.dart';
import '../router/app_router.dart';
import 'common.dart';
import 'interaction_sync.dart';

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

/// 互动目标：视频会同步写入本地媒体库，图文走独立接口以免污染视频点赞/收藏列表。
enum InteractionTarget { video, post }

/// 点赞 / 收藏 / 评分 / 评论入口条，状态乐观更新并在失败时回滚。
///
/// 详情页使用浅色完整形态；播放页使用 [dark] + [compact] 轻量形态。
class InteractionBar extends ConsumerStatefulWidget {
  const InteractionBar({
    super.key,
    required this.videoId,
    this.target = InteractionTarget.video,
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
    this.vertical = false,
    this.showRating = true,
    this.authorId,
    this.authorName,
    this.authorAvatar,
    this.title,
    this.cover,
    this.score,
    this.episodeCount,
    this.categoryName,
    this.tags,
    this.onCommentTap,
    this.onAuthorTap,
    this.onEpisodeTap,
    this.onAction,
    this.onLikedChanged,
    this.onCollectedChanged,
  });

  /// 互动资源 ID（视频 ID 或图文 ID）
  final String videoId;

  /// 互动目标类型，决定点赞/收藏调用的视频或图文接口
  final InteractionTarget target;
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

  /// 播放器右侧竖向互动栏：图标 + 数量 + 作者入口。
  final bool vertical;
  final bool showRating;
  final int? authorId;
  final String? authorName;
  final String? authorAvatar;

  /// 影视资源元数据，用于免登录时写入本地资料表
  final String? title;
  final String? cover;
  final double? score;
  final int? episodeCount;
  final String? categoryName;
  final List<String>? tags;

  final VoidCallback? onCommentTap;
  final VoidCallback? onAuthorTap;

  /// 竖排互动栏的「选集」入口（仅播放页传入）
  final VoidCallback? onEpisodeTap;

  /// 任意操作后回调（播放器用于重置控制栏自动隐藏计时）
  final VoidCallback? onAction;

  /// 点赞状态变化（含失败回滚），供外层同步会话内互动态
  final ValueChanged<bool>? onLikedChanged;

  /// 收藏状态变化（含失败回滚），供外层同步会话内互动态
  final ValueChanged<bool>? onCollectedChanged;

  @override
  ConsumerState<InteractionBar> createState() => _InteractionBarState();
}

class _InteractionBarState extends ConsumerState<InteractionBar> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  late bool _liked;
  late bool _collected;
  late double _myScore;

  /// 同步后的绝对计数；为空时按 widget 传入的基准值 + 本次切换差值计算。
  int? _likeCount;
  int? _collectCount;
  bool _likeBusy = false;
  bool _collectBusy = false;
  bool _rateBusy = false;
  StreamSubscription<InteractionEvent>? _syncSub;

  @override
  void initState() {
    super.initState();
    _applyInitialState();
    _syncSub = InteractionSync.instance.stream.listen(_onExternalSync);
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    super.dispose();
  }

  void _applyInitialState() {
    final existing = InteractionSync.instance.of(
      widget.target,
      widget.videoId,
    );
    _liked = existing?.liked ?? widget.initialLiked;
    _collected = existing?.collected ?? widget.initialCollected;
    _myScore = existing?.myScore ?? widget.initialMyScore;
    _likeCount = existing?.likeCount;
    _collectCount = existing?.collectCount;
  }

  void _onExternalSync(InteractionEvent event) {
    if (!mounted) return;
    if (event.target != widget.target || event.videoId != widget.videoId) {
      return;
    }
    final s = event.snapshot;
    setState(() {
      _liked = s.liked;
      _collected = s.collected;
      _myScore = s.myScore;
      _likeCount = s.likeCount;
      _collectCount = s.collectCount;
    });
  }

  void _publish() {
    InteractionSync.instance.publish(
      widget.target,
      widget.videoId,
      InteractionSnapshot(
        liked: _liked,
        collected: _collected,
        myScore: _myScore,
        likeCount: _displayLikeCount,
        collectCount: _displayCollectCount,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant InteractionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 点赞/收藏是作品级状态（本地库主键为 accountUid+videoId），
    // 仅切换作品时重置；同作品切集（ep 变化）必须保留已点状态。
    if (oldWidget.videoId != widget.videoId ||
        oldWidget.target != widget.target) {
      _applyInitialState();
      _likeBusy = false;
      _collectBusy = false;
      _rateBusy = false;
    }
  }

  void _updateLiked(bool value) {
    if (!mounted || _liked == value) return;
    final nextCount = _countAfter(
      base: widget.likeCount,
      current: _likeCount,
      from: _liked,
      to: value,
      initial: widget.initialLiked,
    );
    setState(() {
      _liked = value;
      _likeCount = nextCount;
    });
    widget.onLikedChanged?.call(value);
    _publish();
  }

  void _updateCollected(bool value) {
    if (!mounted || _collected == value) return;
    final nextCount = _countAfter(
      base: widget.collectCount,
      current: _collectCount,
      from: _collected,
      to: value,
      initial: widget.initialCollected,
    );
    setState(() {
      _collected = value;
      _collectCount = nextCount;
    });
    widget.onCollectedChanged?.call(value);
    _publish();
  }

  static int? _countAfter({
    required int? base,
    required int? current,
    required bool from,
    required bool to,
    required bool initial,
  }) {
    if (from == to) return current;
    if (current != null) {
      final value = current + (to ? 1 : -1);
      return value < 0 ? 0 : value;
    }
    if (base == null) return null;
    if (to == initial) return base;
    final value = base + (to ? 1 : -1);
    return value < 0 ? 0 : value;
  }

  int? get _displayLikeCount {
    if (_likeCount != null) return _likeCount;
    final base = widget.likeCount;
    if (base == null) return null;
    final delta = _liked == widget.initialLiked ? 0 : (_liked ? 1 : -1);
    final value = base + delta;
    return value < 0 ? 0 : value;
  }

  int? get _displayCollectCount {
    if (_collectCount != null) return _collectCount;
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
    if (widget.target == InteractionTarget.post &&
        !ensureInteractionLogin(context, ref)) {
      return;
    }
    final prev = _liked;
    final next = !prev;
    final nextCount = _countAfter(
      base: widget.likeCount,
      current: _likeCount,
      from: prev,
      to: next,
      initial: widget.initialLiked,
    );
    setState(() {
      _liked = next;
      _likeCount = nextCount;
      _likeBusy = true;
    });
    widget.onLikedChanged?.call(next);
    _publish();
    widget.onAction?.call();
    try {
      if (widget.target == InteractionTarget.post) {
        try {
          await _repo.setPostLike(widget.videoId, next);
        } catch (e) {
          if (!mounted) return;
          _updateLiked(prev);
          showInteractionError(context, ref, e);
        }
        return;
      }
      // 免登录也先写入本地 SQLite，并排队等待登录后同步
      try {
        await GetIt.I<LocalLibraryRepository>().setLiked(
          videoId: widget.videoId,
          value: next,
          ep: widget.ep,
          title: widget.title,
          cover: widget.cover,
          score: widget.score,
          episodeCount: widget.episodeCount,
          categoryName: widget.categoryName,
          tags: widget.tags,
          authorId: widget.authorId,
          authorName: widget.authorName,
          authorAvatar: widget.authorAvatar,
        );
      } catch (_) {
        if (mounted) {
          _updateLiked(prev);
          _showInteractionSnack(context, '操作失败，请稍后重试');
        }
        return;
      }
      final auth = ref.read(authProvider).value;
      if (auth == null || !auth.loggedIn) return;
      try {
        await _repo.setLike(widget.videoId, next, ep: widget.ep);
      } catch (e) {
        try {
          await GetIt.I<LocalLibraryRepository>().setLiked(
            videoId: widget.videoId,
            value: prev,
            ep: widget.ep,
            // 补偿入队：远端失败后让后续同步重放「回滚值」，避免队列残留 set 把失败操作补推上去
            enqueue: true,
          );
        } catch (_) {}
        if (!mounted) return;
        _updateLiked(prev);
        showInteractionError(context, ref, e);
      }
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  Future<void> _toggleCollect() async {
    if (_collectBusy) return;
    if (widget.target == InteractionTarget.post &&
        !ensureInteractionLogin(context, ref)) {
      return;
    }
    final prev = _collected;
    final next = !prev;
    final nextCount = _countAfter(
      base: widget.collectCount,
      current: _collectCount,
      from: prev,
      to: next,
      initial: widget.initialCollected,
    );
    setState(() {
      _collected = next;
      _collectCount = nextCount;
      _collectBusy = true;
    });
    widget.onCollectedChanged?.call(next);
    _publish();
    widget.onAction?.call();
    try {
      if (widget.target == InteractionTarget.post) {
        try {
          await _repo.setPostCollect(widget.videoId, next);
        } catch (e) {
          if (!mounted) return;
          _updateCollected(prev);
          showInteractionError(context, ref, e);
        }
        return;
      }
      try {
        await GetIt.I<LocalLibraryRepository>().setCollected(
          videoId: widget.videoId,
          value: next,
          ep: widget.ep,
          title: widget.title,
          cover: widget.cover,
          score: widget.score,
          episodeCount: widget.episodeCount,
          categoryName: widget.categoryName,
          tags: widget.tags,
          authorId: widget.authorId,
          authorName: widget.authorName,
          authorAvatar: widget.authorAvatar,
        );
      } catch (_) {
        if (mounted) {
          _updateCollected(prev);
          _showInteractionSnack(context, '操作失败，请稍后重试');
        }
        return;
      }
      final auth = ref.read(authProvider).value;
      if (auth == null || !auth.loggedIn) return;
      try {
        await _repo.setCollect(widget.videoId, next, ep: widget.ep);
      } catch (e) {
        try {
          await GetIt.I<LocalLibraryRepository>().setCollected(
            videoId: widget.videoId,
            value: prev,
            ep: widget.ep,
            // 补偿入队：远端失败后让后续同步重放「回滚值」
            enqueue: true,
          );
        } catch (_) {}
        if (!mounted) return;
        _updateCollected(prev);
        showInteractionError(context, ref, e);
      }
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
    _publish();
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
      _publish();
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

  void _onAuthorTap() {
    widget.onAction?.call();
    final tap = widget.onAuthorTap;
    if (tap != null) {
      tap();
      return;
    }
    final id = widget.authorId;
    if (id == null || id <= 0) {
      _showInteractionSnack(context, '作者信息加载中');
      return;
    }
    context.router.push(AuthorRoute(id: '$id'));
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

    if (widget.vertical) {
      final avatar = widget.authorAvatar?.trim() ?? '';
      final resolvedAvatar = GetIt.I<HgRuntimeConfig>().resolveCover(avatar);
      return SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AuthorEntry(
              avatar: resolvedAvatar,
              name: widget.authorName?.trim() ?? '',
              onTap: _onAuthorTap,
            ),
            const SizedBox(height: 14),
            _VerticalActionButton(
              icon: _liked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label: t.mine.like,
              count: _displayLikeCount,
              color: _liked ? const Color(0xFFFF4D6D) : foreground,
              onTap: _toggleLike,
            ),
            const SizedBox(height: 12),
            _VerticalActionButton(
              icon: _collected
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              label: t.mine.collect,
              count: _displayCollectCount,
              color: _collected ? const Color(0xFFFFC857) : foreground,
              onTap: _toggleCollect,
            ),
            const SizedBox(height: 12),
            _VerticalActionButton(
              icon: Icons.chat_bubble_outline_rounded,
              label: kInteractionComments,
              count: widget.commentCount,
              color: foreground,
              onTap: _onCommentTap,
            ),
            if (widget.onEpisodeTap != null) ...[
              const SizedBox(height: 12),
              _VerticalActionButton(
                icon: Icons.playlist_play_rounded,
                label: t.detail.episodes,
                count: null,
                color: foreground,
                onTap: widget.onEpisodeTap!,
              ),
            ],
          ],
        ),
      );
    }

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

/// 右侧竖向互动按钮：大图标 + 数量 + 文案，带轻微阴影保证在视频画面上可读。
class _VerticalActionButton extends StatefulWidget {
  const _VerticalActionButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int? count;
  final Color? color;
  final VoidCallback onTap;

  @override
  State<_VerticalActionButton> createState() => _VerticalActionButtonState();
}

class _VerticalActionButtonState extends State<_VerticalActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.count == null || widget.count! <= 0
        ? widget.label
        : _formatCount(widget.count!);
    return Semantics(
      button: true,
      label: '${widget.label} ${widget.count ?? 0}',
      child: InkWell(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          setState(() => _pressed = false);
          unawaited(HapticFeedback.selectionClick());
          widget.onTap();
        },
        borderRadius: BorderRadius.circular(28),
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Icon(
                      widget.icon,
                      size: 27,
                      color: widget.color ?? Colors.white,
                      shadows: const [
                        Shadow(offset: Offset(0, 1), blurRadius: 3),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    shadows: [Shadow(offset: Offset(0, 1), blurRadius: 3)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatCount(int value) {
    if (value >= 10000) {
      final wan = value / 10000;
      return '${wan.toStringAsFixed(wan >= 10 ? 0 : 1)}万';
    }
    return '$value';
  }
}

/// 作者头像入口：点击进入对应作者个人中心。
class _AuthorEntry extends StatelessWidget {
  const _AuthorEntry({
    required this.avatar,
    required this.name,
    required this.onTap,
  });

  final String avatar;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: name.isEmpty ? '作者主页' : '作者 $name',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: avatar.isEmpty
                      ? const ColoredBox(
                          color: Color(0xFF3B3B3B),
                          child: Icon(
                            Icons.person_rounded,
                            size: 24,
                            color: Colors.white,
                          ),
                        )
                      : CoverImage(
                          url: avatar,
                          fit: BoxFit.cover,
                          placeholderColor: const Color(0xFF3B3B3B),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              name.isEmpty ? '作者' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                shadows: [Shadow(offset: Offset(0, 1), blurRadius: 3)],
              ),
            ),
          ],
        ),
      ),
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

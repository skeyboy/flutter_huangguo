import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';

/// 详情页稳定控件标识，便于 widget 测试定位。
class DesktopDetailKeys {
  DesktopDetailKeys._();

  static const like = ValueKey<String>('desktop_detail.like');
  static const collect = ValueKey<String>('desktop_detail.collect');
  static const comment = ValueKey<String>('desktop_detail.comment');
  static ValueKey<String> rate(int score) =>
      ValueKey<String>('desktop_detail.rate.$score');
  static const resumeBadge = ValueKey<String>('desktop_detail.resumeBadge');
  static const author = ValueKey<String>('desktop_detail.author');
  static const filterTitle = ValueKey<String>('desktop_detail.filterTitle');

  static ValueKey<String> tag(String tag) =>
      ValueKey<String>('desktop_detail.tag.$tag');
}

/// 桌面详情页互动条：点赞 / 收藏 / 评分 / 评论。
///
/// 与移动端保持一致的乐观更新与失败回退：先写本地 SQLite（若已注册），
/// 再按登录态调用远端接口；任一环节失败均回滚 UI 并提示。
class DesktopInteractionBar extends StatefulWidget {
  const DesktopInteractionBar({
    required this.detail,
    required this.ep,
    required this.onCommentTap,
    super.key,
  });

  final VideoDetail detail;
  final int ep;
  final VoidCallback onCommentTap;

  @override
  State<DesktopInteractionBar> createState() => _DesktopInteractionBarState();
}

class _DesktopInteractionBarState extends State<DesktopInteractionBar> {
  late bool _liked;
  late bool _collected;
  late double _myScore;
  int? _likeCount;
  int? _collectCount;
  bool _likeBusy = false;
  bool _collectBusy = false;
  bool _rateBusy = false;

  @override
  void initState() {
    super.initState();
    _applyInitial(null);
  }

  @override
  void didUpdateWidget(covariant DesktopInteractionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail.id != widget.detail.id) {
      _applyInitial(null);
    }
  }

  void _applyInitial(DesktopInteractionBar? old) {
    final json = widget.detail.toJson();
    final interaction = json['interaction'] is Map
        ? Map<String, dynamic>.from(json['interaction'] as Map)
        : json;
    final detail = widget.detail;
    _liked =
        _boolOf(interaction, const ['liked', 'is_liked']) ??
        detail.liked ??
        false;
    _collected =
        _boolOf(interaction, const ['collected', 'is_collected']) ??
        detail.collected ??
        false;
    _myScore =
        _doubleOf(interaction, const ['my_score', 'my_rating', 'myScore']) ?? 0;
    _likeCount = detail.like;
    _collectCount = detail.collect;
  }

  bool? _boolOf(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final v = json[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        if (v == '1' || v.toLowerCase() == 'true') return true;
        if (v == '0' || v.toLowerCase() == 'false') return false;
      }
    }
    return null;
  }

  double? _doubleOf(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final v = json[key];
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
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
    final base = widget.detail.like;
    if (base == null) return null;
    final initial = widget.detail.liked ?? false;
    final delta = _liked == initial ? 0 : (_liked ? 1 : -1);
    final value = base + delta;
    return value < 0 ? 0 : value;
  }

  int? get _displayCollectCount {
    if (_collectCount != null) return _collectCount;
    final base = widget.detail.collect;
    if (base == null) return null;
    final initial = widget.detail.collected ?? false;
    final delta = _collected == initial ? 0 : (_collected ? 1 : -1);
    final value = base + delta;
    return value < 0 ? 0 : value;
  }

  String _localized(String zh, String en) =>
      LocaleSettings.currentLocale == AppLocale.en ? en : zh;

  void _snack(String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _writeLocalLike(bool value, {bool enqueue = true}) async {
    final local = tryGet<LocalLibraryRepository>();
    if (local == null) return;
    final d = widget.detail;
    await local.setLiked(
      videoId: d.id,
      value: value,
      ep: widget.ep,
      title: d.title,
      cover: d.cover,
      score: d.score,
      episodeCount: d.episodeCount,
      categoryName: d.cateId,
      tags: d.tags,
      authorId: d.authorId,
      authorName: d.authorName,
      authorAvatar: d.authorAvatar,
      enqueue: enqueue,
    );
  }

  Future<void> _writeLocalCollect(bool value, {bool enqueue = true}) async {
    final local = tryGet<LocalLibraryRepository>();
    if (local == null) return;
    final d = widget.detail;
    await local.setCollected(
      videoId: d.id,
      value: value,
      ep: widget.ep,
      title: d.title,
      cover: d.cover,
      score: d.score,
      episodeCount: d.episodeCount,
      categoryName: d.cateId,
      tags: d.tags,
      authorId: d.authorId,
      authorName: d.authorName,
      authorAvatar: d.authorAvatar,
      enqueue: enqueue,
    );
  }

  void _rollbackLike(bool prev) {
    if (!mounted) return;
    setState(() {
      _liked = prev;
      _likeCount = widget.detail.like;
    });
  }

  void _rollbackCollect(bool prev) {
    if (!mounted) return;
    setState(() {
      _collected = prev;
      _collectCount = widget.detail.collect;
    });
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    final prev = _liked;
    final next = !prev;
    setState(() {
      _liked = next;
      _likeCount = _countAfter(
        base: widget.detail.like,
        current: _likeCount,
        from: prev,
        to: next,
        initial: widget.detail.liked ?? false,
      );
      _likeBusy = true;
    });
    try {
      try {
        await _writeLocalLike(next);
      } catch (_) {
        _rollbackLike(prev);
        _snack(_localized('操作失败，请稍后重试', 'Failed, please retry'));
        return;
      }
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) return;
      try {
        await repo.setLike(widget.detail.id, next, ep: widget.ep);
      } catch (e) {
        try {
          await _writeLocalLike(prev, enqueue: true);
        } catch (_) {}
        _rollbackLike(prev);
        _snack('${_localized('操作失败', 'Failed')}: $e');
      }
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  Future<void> _toggleCollect() async {
    if (_collectBusy) return;
    final prev = _collected;
    final next = !prev;
    setState(() {
      _collected = next;
      _collectCount = _countAfter(
        base: widget.detail.collect,
        current: _collectCount,
        from: prev,
        to: next,
        initial: widget.detail.collected ?? false,
      );
      _collectBusy = true;
    });
    try {
      try {
        await _writeLocalCollect(next);
      } catch (_) {
        _rollbackCollect(prev);
        _snack(_localized('操作失败，请稍后重试', 'Failed, please retry'));
        return;
      }
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) return;
      try {
        await repo.setCollect(widget.detail.id, next, ep: widget.ep);
      } catch (e) {
        try {
          await _writeLocalCollect(prev, enqueue: true);
        } catch (_) {}
        _rollbackCollect(prev);
        _snack('${_localized('操作失败', 'Failed')}: $e');
      }
    } finally {
      if (mounted) setState(() => _collectBusy = false);
    }
  }

  Future<void> _rate(double score) async {
    if (_rateBusy || _myScore == score) return;
    final prev = _myScore;
    setState(() {
      _myScore = score;
      _rateBusy = true;
    });
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) return;
      await repo.rate(widget.detail.id, score);
      if (mounted) {
        _snack(_localized('评分成功', 'Rated successfully'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _myScore = prev);
        _snack('${_localized('操作失败', 'Failed')}: $e');
      }
    } finally {
      if (mounted) setState(() => _rateBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final active = scheme.primary;
    final inactive = scheme.onSurfaceVariant;

    Widget action({
      required Key key,
      required IconData icon,
      required String label,
      required int? count,
      required bool selected,
      required VoidCallback onTap,
    }) {
      final text = count == null || count <= 0 ? label : '$label $count';
      return TextButton.icon(
        key: key,
        style: TextButton.styleFrom(
          foregroundColor: selected ? active : inactive,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          backgroundColor: selected
              ? active.withValues(alpha: 0.1)
              : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(text, style: const TextStyle(fontSize: 12.5)),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        action(
          key: DesktopDetailKeys.like,
          icon: _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
          label: t.desktop.likes,
          count: _displayLikeCount,
          selected: _liked,
          onTap: _toggleLike,
        ),
        action(
          key: DesktopDetailKeys.collect,
          icon: _collected ? Icons.bookmark : Icons.bookmark_border,
          label: t.desktop.collects,
          count: _displayCollectCount,
          selected: _collected,
          onTap: _toggleCollect,
        ),
        action(
          key: DesktopDetailKeys.comment,
          icon: Icons.mode_comment_outlined,
          label: t.desktop.comments,
          count: widget.detail.commentCount,
          selected: false,
          onTap: widget.onCommentTap,
        ),
        const SizedBox(width: 8),
        Text(
          '${_localized('评分', 'Rate')}:',
          style: TextStyle(fontSize: 12, color: inactive),
        ),
        for (var i = 1; i <= 5; i++)
          IconButton(
            key: DesktopDetailKeys.rate(i),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
            tooltip: '${_localized('评分', 'Rate')} $i',
            icon: Icon(
              i.toDouble() <= _myScore ? Icons.star : Icons.star_border,
              size: 18,
              color: i.toDouble() <= _myScore ? Colors.amber : inactive,
            ),
            onPressed: () => _rate(i.toDouble()),
          ),
      ],
    );
  }
}

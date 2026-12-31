import 'dart:async';

import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart' show tryGet;
import '../../theme/app_theme.dart';
import '../detail/comment_dialog.dart';

/// 桌面播放页右侧互动浮层稳定标识。
class PlayerInteractionKeys {
  PlayerInteractionKeys._();

  static const rail = ValueKey<String>('desktop_player.interactionRail');
  static const like = ValueKey<String>('desktop_player.interactionLike');
  static const collect = ValueKey<String>('desktop_player.interactionCollect');
  static const comment = ValueKey<String>('desktop_player.interactionComment');
  static const toast = ValueKey<String>('desktop_player.interactionToast');
}

/// 播放页点赞/收藏互动状态：与详情页互动条共用同一套乐观更新与失败回退逻辑。
///
/// 轻提示在成功或失败后弹出，自动消失。状态由播放页持有，普通态与全屏态共享。
class PlayerInteractionState extends ChangeNotifier {
  PlayerInteractionState({
    LocalLibraryRepository? library,
    HuangguoRepository? repository,
    Duration toastDuration = const Duration(milliseconds: 1600),
  })  : _library = library,
        _repository = repository,
        _toastDuration = toastDuration;

  final LocalLibraryRepository? _library;
  final HuangguoRepository? _repository;
  final Duration _toastDuration;

  VideoDetail? _detail;
  int _ep = 1;
  bool _liked = false;
  bool _collected = false;
  int? _likeCount;
  int? _collectCount;
  bool _likeBusy = false;
  bool _collectBusy = false;
  String? _toast;
  int _toastNonce = 0;
  Timer? _toastTimer;
  bool _disposed = false;

  VideoDetail? get detail => _detail;
  int get ep => _ep;
  bool get liked => _liked;
  bool get collected => _collected;
  int? get likeCount => _likeCount;
  int? get collectCount => _collectCount;
  String? get toast => _toast;
  int get toastNonce => _toastNonce;

  /// 随播放详情/剧集变化同步互动初值；仅切换作品时重置选中态。
  void updateDetail(VideoDetail? detail, int ep) {
    if (detail == null || _disposed) return;
    final episodeChanged = _ep != ep;
    _ep = ep;
    final isNewVideo = _detail?.id != detail.id;
    if (!isNewVideo && !episodeChanged) return;
    _detail = detail;
    if (isNewVideo) {
      final json = detail.toJson();
      final interaction = json['interaction'] is Map
          ? Map<String, dynamic>.from(json['interaction'] as Map)
          : json;
      _liked = _boolOf(interaction, const ['liked', 'is_liked']) ??
          detail.liked ??
          false;
      _collected = _boolOf(interaction, const ['collected', 'is_collected']) ??
          detail.collected ??
          false;
      _likeCount = detail.like;
      _collectCount = detail.collect;
    }
    notifyListeners();
  }

  static bool? _boolOf(Map<String, dynamic> json, List<String> keys) {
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

  static int? _countAfter({
    required int? current,
    required int? base,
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

  void showToast(String message) {
    if (_disposed) return;
    _toast = message;
    _toastNonce++;
    notifyListeners();
    _toastTimer?.cancel();
    _toastTimer = Timer(_toastDuration, () {
      if (_disposed) return;
      _toast = null;
      notifyListeners();
    });
  }

  Future<void> toggleLike(Translations t) async {
    final d = _detail;
    if (d == null || _likeBusy || _disposed) return;
    final prev = _liked;
    final next = !prev;
    setStateSafe(() {
      _liked = next;
      _likeCount = _countAfter(
        current: _likeCount,
        base: d.like,
        from: prev,
        to: next,
        initial: d.liked ?? false,
      );
      _likeBusy = true;
    });
    try {
      final local = _library ?? tryGet<LocalLibraryRepository>();
      if (local != null) {
        await local.setLiked(
          videoId: d.id,
          value: next,
          ep: _ep,
          title: d.title,
          cover: d.cover,
          score: d.score,
          episodeCount: d.episodeCount,
          categoryName: d.cateId,
          tags: d.tags,
          authorId: d.authorId,
          authorName: d.authorName,
          authorAvatar: d.authorAvatar,
          enqueue: true,
        );
      }
      final repo = _repository ?? tryGet<HuangguoRepository>();
      if (repo != null) {
        try {
          await repo.setLike(d.id, next, ep: _ep);
        } catch (_) {
          if (local != null) {
            try {
              await local.setLiked(
                videoId: d.id,
                value: prev,
                ep: _ep,
                title: d.title,
                cover: d.cover,
                score: d.score,
                episodeCount: d.episodeCount,
                categoryName: d.cateId,
                tags: d.tags,
                authorId: d.authorId,
                authorName: d.authorName,
                authorAvatar: d.authorAvatar,
                enqueue: true,
              );
            } catch (_) {}
          }
          rethrow;
        }
      }
      showToast(next ? t.desktop.toastLiked : t.desktop.toastUnliked);
    } catch (_) {
      setStateSafe(() {
        _liked = prev;
        _likeCount = d.like;
      });
      showToast(t.desktop.toastFailed);
    } finally {
      setStateSafe(() => _likeBusy = false);
    }
  }

  Future<void> toggleCollect(Translations t) async {
    final d = _detail;
    if (d == null || _collectBusy || _disposed) return;
    final prev = _collected;
    final next = !prev;
    setStateSafe(() {
      _collected = next;
      _collectCount = _countAfter(
        current: _collectCount,
        base: d.collect,
        from: prev,
        to: next,
        initial: d.collected ?? false,
      );
      _collectBusy = true;
    });
    try {
      final local = _library ?? tryGet<LocalLibraryRepository>();
      if (local != null) {
        await local.setCollected(
          videoId: d.id,
          value: next,
          ep: _ep,
          title: d.title,
          cover: d.cover,
          score: d.score,
          episodeCount: d.episodeCount,
          categoryName: d.cateId,
          tags: d.tags,
          authorId: d.authorId,
          authorName: d.authorName,
          authorAvatar: d.authorAvatar,
          enqueue: true,
        );
      }
      final repo = _repository ?? tryGet<HuangguoRepository>();
      if (repo != null) {
        try {
          await repo.setCollect(d.id, next, ep: _ep);
        } catch (_) {
          if (local != null) {
            try {
              await local.setCollected(
                videoId: d.id,
                value: prev,
                ep: _ep,
                title: d.title,
                cover: d.cover,
                score: d.score,
                episodeCount: d.episodeCount,
                categoryName: d.cateId,
                tags: d.tags,
                authorId: d.authorId,
                authorName: d.authorName,
                authorAvatar: d.authorAvatar,
                enqueue: true,
              );
            } catch (_) {}
          }
          rethrow;
        }
      }
      showToast(next ? t.desktop.toastCollected : t.desktop.toastUncollected);
    } catch (_) {
      setStateSafe(() {
        _collected = prev;
        _collectCount = d.collect;
      });
      showToast(t.desktop.toastFailed);
    } finally {
      setStateSafe(() => _collectBusy = false);
    }
  }

  Future<void> openComments(BuildContext context) async {
    final d = _detail;
    if (d == null) return;
    await showDesktopCommentDialog(context, videoId: d.id, ep: _ep);
  }

  void setStateSafe(void Function() fn) {
    if (!_disposed) {
      fn();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _toastTimer?.cancel();
    super.dispose();
  }
}

/// 桌面播放页右侧红果式互动浮层：点赞 / 收藏 / 评论 + 短时轻提示。
class PlayerInteractionRail extends StatelessWidget {
  const PlayerInteractionRail({
    super.key,
    required this.state,
    required this.t,
  });

  final PlayerInteractionState state;
  final Translations t;

  static String _formatCount(int? count) {
    if (count == null || count <= 0) return '';
    if (count >= 10000) return '${(count / 10000).toStringAsFixed(1)}w';
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final toast = state.toast;
        return Stack(
          key: PlayerInteractionKeys.rail,
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 44, right: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _action(
                    key: PlayerInteractionKeys.like,
                    icon: state.liked
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                    active: state.liked,
                    tooltip: '${t.desktop.likes} (K)',
                    count: _formatCount(state.likeCount),
                    onTap: () => unawaited(state.toggleLike(t)),
                  ),
                  const SizedBox(height: 12),
                  _action(
                    key: PlayerInteractionKeys.collect,
                    icon: state.collected
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    active: state.collected,
                    tooltip: '${t.desktop.collects} (B)',
                    count: _formatCount(state.collectCount),
                    onTap: () => unawaited(state.toggleCollect(t)),
                  ),
                  const SizedBox(height: 12),
                  _action(
                    key: PlayerInteractionKeys.comment,
                    icon: Icons.mode_comment_outlined,
                    active: false,
                    tooltip: '${t.desktop.comments} (R)',
                    count: _formatCount(state.detail?.commentCount),
                    onTap: () => unawaited(state.openComments(context)),
                  ),
                ],
              ),
            ),
            if (toast != null)
              Positioned(
                top: 4,
                right: 8,
                child: DecoratedBox(
                  key: PlayerInteractionKeys.toast,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      toast,
                      key: ValueKey<int>(state.toastNonce),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _action({
    required Key key,
    required IconData icon,
    required bool active,
    required String tooltip,
    required String count,
    required VoidCallback onTap,
  }) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: tooltip,
          child: IconButton(
            onPressed: onTap,
            icon: Icon(icon, size: 19),
            color: active ? AppColors.brand : Colors.white,
            splashRadius: 20,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
        ),
        if (count.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              count,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.brand : Colors.white70,
              ),
            ),
          ),
      ],
    );
  }
}

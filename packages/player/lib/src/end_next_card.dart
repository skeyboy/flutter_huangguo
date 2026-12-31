import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 片尾卡片类型：本剧下一集预告 / 完结后推荐下一部作品。
enum PlayerEndNextKind { nextEpisode, recommendation }

/// 红果式片尾「下集预告卡 / 推荐下一部」。
///
/// 有下一集时展示下一集标题与集号；无下一集且拿到推荐作品时展示封面与标题；
/// 未提供推荐时只展示重播入口，不伪造推荐内容。
class PlayerEndNextCard extends StatelessWidget {
  const PlayerEndNextCard({
    super.key,
    required this.t,
    required this.kind,
    required this.title,
    required this.onReplay,
    this.subtitle,
    this.coverUrl,
    this.onTap,
    this.loading = false,
    this.onDismiss,
    this.dismissLabel,
  });

  static const Key cardKey = Key('player-end-next-card');
  static const Key tapKey = Key('player-end-next-card-tap');
  static const Key replayKey = Key('player-end-next-card-replay');
  static const Key dismissKey = Key('player-end-next-card-dismiss');
  static const Key titleKey = Key('player-end-next-card-title');

  final Translations t;
  final PlayerEndNextKind kind;
  final String title;
  final String? subtitle;
  final String? coverUrl;
  final VoidCallback? onTap;
  final VoidCallback onReplay;
  final bool loading;

  /// 提前推荐小窗的「关闭提示」入口；提供时替代重播按钮。
  final VoidCallback? onDismiss;
  final String? dismissLabel;

  @override
  Widget build(BuildContext context) {
    final tag = kind == PlayerEndNextKind.nextEpisode
        ? t.player.nextEpisodePreview
        : t.player.recommendNext;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: DecoratedBox(
          key: cardKey,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: tapKey,
                    borderRadius: BorderRadius.circular(10),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Row(
                        children: [
                          _Cover(coverUrl: coverUrl),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.88),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    tag,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  title,
                                  key: titleKey,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (subtitle != null && subtitle!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    subtitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (loading)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else if (onTap != null)
                            const Icon(
                              Icons.play_circle_filled_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: onDismiss != null
                      ? TextButton.icon(
                          key: dismissKey,
                          onPressed: onDismiss,
                          icon: const Icon(Icons.close_rounded, size: 15),
                          label: Text(
                            dismissLabel ?? t.player.dismissHint,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                        )
                      : TextButton.icon(
                          key: replayKey,
                          onPressed: onReplay,
                          icon: const Icon(Icons.replay_rounded, size: 15),
                          label: Text(
                            t.common.retry,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({this.coverUrl});

  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final url = coverUrl?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 48,
        height: 64,
        child: url.isEmpty
            ? Container(
                color: Colors.white.withValues(alpha: 0.1),
                child: const Icon(
                  Icons.movie_creation_outlined,
                  color: Colors.white54,
                  size: 24,
                ),
              )
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.white.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white38,
                    size: 22,
                  ),
                ),
              ),
      ),
    );
  }
}

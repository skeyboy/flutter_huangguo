import 'package:material_ui/material_ui.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';

import 'common.dart';

/// 竖向视频卡片（封面 + 标题 + 集数 + 评分）
class VideoCardTile extends StatelessWidget {
  const VideoCardTile({
    required this.card,
    required this.config,
    this.onTap,
    this.width = 120,
    super.key,
  });

  final VideoCard card;
  final HgRuntimeConfig config;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final cover = config.resolveCover(card.cover ?? card.image ?? '');
    final episodeText = (card.episodeCount ?? 0) > 0
        ? '${card.episodeCount}集'
        : '';
    // 内存解码降采样：按卡片实际显示宽度限制解码像素，减少大图列表的纹理内存与滑动掉帧
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * dpr).clamp(160.0, 480.0).toInt();
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverImage(url: cover, memCacheWidth: cacheWidth),
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0x00000000),
                                Color(0x8A000000),
                              ],
                              stops: [0.0, 0.55, 1.0],
                            ),
                          ),
                        ),
                      ),
                      if (episodeText.isNotEmpty)
                        Positioned(
                          right: 7,
                          bottom: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Text(
                              episodeText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              card.title.trim().isEmpty ? card.id : card.title.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                if ((card.score ?? 0) > 0) ...[
                  Icon(
                    Icons.star_rounded,
                    size: 13,
                    color: Colors.amber.shade700,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    (card.score ?? 0).toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const Spacer(),
                if ((card.hot ?? 0) > 0)
                  Text(
                    '${_formatHot(card.hot!)} 热度',
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatHot(int value) {
    if (value >= 100000000) {
      return '${(value / 100000000).toStringAsFixed(1)}亿';
    }
    if (value >= 10000) {
      return '${(value / 10000).toStringAsFixed(1)}万';
    }
    return '$value';
  }
}

/// 横向瀑布流卡片网格
class VideoGrid extends StatelessWidget {
  const VideoGrid({
    required this.cards,
    required this.config,
    this.onTap,
    super.key,
  });

  final List<VideoCard> cards;
  final HgRuntimeConfig config;
  final void Function(VideoCard card)? onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      scrollCacheExtent: const ScrollCacheExtent.pixels(600),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 14,
        childAspectRatio: 0.56,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        return RepaintBoundary(
          child: VideoCardTile(
            card: card,
            config: config,
            onTap: () => onTap?.call(card),
          ),
        );
      },
    );
  }
}

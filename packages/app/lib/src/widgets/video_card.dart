import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
    final episodeText =
        (card.episodeCount ?? 0) > 0 ? '${card.episodeCount}集' : '';
    // 内存解码降采样：按卡片实际显示宽度限制解码像素，减少大图列表的纹理内存与滑动掉帧
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * dpr).clamp(160.0, 480.0).toInt();
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: CoverImage(url: cover, memCacheWidth: cacheWidth),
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
                if ((card.score ?? 0) > 0)
                  Icon(Icons.star, size: 12, color: Colors.amber.shade700),
                if ((card.score ?? 0) > 0)
                  Text(
                    (card.score ?? 0).toStringAsFixed(1),
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                const Spacer(),
                if (episodeText.isNotEmpty)
                  Text(episodeText,
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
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

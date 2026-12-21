import 'package:flutter/material.dart';
import 'package:hg_l10n/hg_l10n.dart';

import 'cover_provider.dart';

/// 加载中
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// 错误态（带重试）
class ErrorView extends StatelessWidget {
  const ErrorView({this.message, this.onRetry, super.key});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message ?? t.common.error, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(t.common.retry)),
            ],
          ],
        ),
      ),
    );
  }
}

/// 空态
class EmptyView extends StatelessWidget {
  const EmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(t.common.empty),
        ],
      ),
    );
  }
}

/// 由封面地址生成稳定的垫底色（加载中/失败时使用，避免闪烁灰块）
Color coverTint(String url) {
  if (url.isEmpty) return Colors.grey.shade300;
  final h = url.hashCode;
  final hue = (h % 360).abs().toDouble();
  return HSLColor.fromAHSL(1, hue, 0.28, 0.36).toColor();
}

/// 封面图：CDN 上为 AES-128-CBC 密文，经 [HgCoverImageProvider] 下载解密后展示
class CoverImage extends StatelessWidget {
  const CoverImage({
    required this.url,
    this.fit,
    this.placeholderColor,
    this.lazy = true,
    super.key,
  });

  final String url;
  final BoxFit? fit;

  /// 垫底色（默认按 URL 计算稳定色）
  final Color? placeholderColor;
  final bool lazy;

  @override
  Widget build(BuildContext context) {
    final tint = placeholderColor ?? coverTint(url);
    if (url.isEmpty) {
      return Container(color: tint);
    }
    return Image(
      image: HgCoverImageProvider(url),
      fit: fit ?? BoxFit.cover,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return Container(color: tint);
      },
      errorBuilder: (_, __, ___) => Container(
        color: tint,
        child: const Icon(Icons.broken_image_outlined, color: Colors.white54),
      ),
    );
  }
}

/// 分区标题（标题 + 更多）
class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.onMore, super.key});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (onMore != null)
            GestureDetector(
              onTap: onMore,
              child: Row(
                children: [
                  Text(t.home.more,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

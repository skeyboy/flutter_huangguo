import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_l10n/hg_l10n.dart';

import 'cover_cache_manager.dart';
import 'hg_icons.dart';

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
            const HgIcon(HgIcons.error, size: 48, color: Colors.grey),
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
          const HgIcon(HgIcons.empty, size: 48, color: Colors.grey),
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

/// 封面图：CDN 上为 AES-128-CBC 密文，经 [HgCoverCacheManager] 解密并使用
/// `cached_network_image` 做磁盘/内存缓存、降采样与灰色 SVG 占位。
class CoverImage extends StatefulWidget {
  const CoverImage({
    required this.url,
    this.fit,
    this.placeholderColor,
    this.lazy = true,
    this.memCacheWidth,
    this.memCacheHeight,
    super.key,
  });

  final String url;
  final BoxFit? fit;

  /// 垫底色（默认使用灰色 SVG 占位图）
  final Color? placeholderColor;
  final bool lazy;

  /// 内存解码降采样尺寸，列表缩略图建议传入目标宽度（逻辑像素 * 设备像素比）
  final int? memCacheWidth;
  final int? memCacheHeight;

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  static const int _maxRetries = 2;

  Timer? _retryTimer;
  int _retryCount = 0;
  int _retryGeneration = 0;

  @override
  void didUpdateWidget(covariant CoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _retryTimer?.cancel();
      _retryCount = 0;
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  void _onLoadError(Object error) {
    if (!mounted || _retryCount >= _maxRetries) return;
    _retryTimer?.cancel();
    _retryCount++;
    _retryTimer = Timer(Duration(milliseconds: 250 * _retryCount), () {
      if (!mounted) return;
      setState(() => _retryGeneration++);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty) {
      return HgPlaceholder.cover(tint: widget.placeholderColor);
    }
    return CachedNetworkImage(
      key: ValueKey(_retryGeneration),
      imageUrl: widget.url,
      cacheManager: HgCoverCacheManager.instance,
      fit: widget.fit ?? BoxFit.cover,
      memCacheWidth: widget.memCacheWidth,
      memCacheHeight: widget.memCacheHeight,
      useOldImageOnUrlChange: true,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      placeholder: (context, _) =>
          HgPlaceholder.cover(tint: widget.placeholderColor),
      errorWidget: (context, _, __) => HgPlaceholder.cover(
        tint: widget.placeholderColor,
        showError: _retryCount >= _maxRetries,
      ),
      errorListener: _onLoadError,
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
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 20,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  scheme.primary,
                  scheme.primary.withValues(alpha: 0.55),
                ],
              ),
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.24),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          if (onMore != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onMore,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.home.more,
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    HgIcon(
                      HgIcons.chevronRight,
                      size: 14,
                      color: scheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

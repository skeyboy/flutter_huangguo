import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'cover_cache_manager.dart';
import 'cover_provider.dart';
import 'hg_icons.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  const ErrorView({this.message, this.onRetry, super.key});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HgIcon(HgIcons.error, size: 44, color: color),
            const SizedBox(height: 12),
            Text(
              message ?? t.common.error,
              textAlign: TextAlign.center,
              style: TextStyle(color: color),
            ),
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

class EmptyView extends StatelessWidget {
  const EmptyView({this.message, this.onRetry, super.key});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HgIcon(HgIcons.empty, size: 44, color: color),
          const SizedBox(height: 12),
          Text(message ?? t.common.empty, style: TextStyle(color: color)),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(t.common.retry)),
          ],
        ],
      ),
    );
  }
}

String formatCompactCount(BuildContext context, int value) {
  try {
    final locale = Localizations.localeOf(context).toString();
    return NumberFormat.compact(locale: locale).format(value);
  } catch (_) {
    return '$value';
  }
}

Color coverTint(String url) {
  if (url.isEmpty) return Colors.grey.shade300;
  final hue = (url.hashCode % 360).abs().toDouble();
  return HSLColor.fromAHSL(1, hue, 0.28, 0.36).toColor();
}

/// 加密封面图（复用 HgCoverStore 的 AES-128-CBC 解密与磁盘缓存）。
class CoverImage extends StatefulWidget {
  const CoverImage({
    required this.url,
    this.fit,
    this.placeholderColor,
    this.memCacheWidth,
    this.memCacheHeight,
    super.key,
  });

  final String url;
  final BoxFit? fit;
  final Color? placeholderColor;
  final int? memCacheWidth;
  final int? memCacheHeight;

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  static const int _maxRetries = 3;
  Timer? _retryTimer;
  int _retryCount = 0;
  int _generation = 0;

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

  void _onError(Object _) {
    unawaited(HgCoverStore.invalidate(widget.url));
    if (_retryCount < _maxRetries && mounted) {
      _retryCount++;
      _retryTimer?.cancel();
      _retryTimer = Timer(Duration(milliseconds: 300 * _retryCount), () {
        if (mounted) setState(() => _generation++);
      });
    }
  }

  Future<void> _retryNow() async {
    _retryCount = 0;
    await HgCoverStore.invalidate(widget.url);
    if (mounted) setState(() => _generation++);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty) {
      return HgPlaceholder.cover(tint: widget.placeholderColor);
    }
    // 同时传 memCacheWidth 与 memCacheHeight 时，底层 ResizeImage 默认按 exact
    // 策略把位图强行改成该宽高（等同 BoxFit.fill），宽高比不一致的封面会被压扁
    // 拉伸（横版专题封面进竖版位尤其明显）。这里只保留一个约束让解码按原图比例
    // 缩放，剩余裁切交给 BoxFit.cover。
    final cacheWidth = widget.memCacheWidth;
    final cacheHeight = cacheWidth == null ? widget.memCacheHeight : null;
    return CachedNetworkImage(
      key: ValueKey(_generation),
      imageUrl: widget.url,
      cacheManager: HgCoverCacheManager.instance,
      fit: widget.fit ?? BoxFit.cover,
      memCacheWidth: cacheWidth,
      memCacheHeight: cacheHeight,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholder: (context, _) =>
          HgPlaceholder.cover(tint: widget.placeholderColor),
      errorWidget: (context, _, __) => GestureDetector(
        onTap: () => unawaited(_retryNow()),
        child: HgPlaceholder.cover(
          tint: widget.placeholderColor,
          showError: _retryCount >= _maxRetries,
        ),
      ),
      errorListener: _onError,
    );
  }
}

/// 桌面卡片右键菜单动作标识。
class DesktopCardMenuAction {
  const DesktopCardMenuAction._();

  static const String play = 'play';
  static const String detail = 'detail';
}

/// 卡片右键菜单的「查看详情」文案（l10n 暂无对应键时的本地化兜底）。
String desktopViewDetailsLabel(BuildContext context) =>
    LocaleSettings.currentLocale == AppLocale.en ? 'View details' : '查看详情';

/// 弹出桌面卡片右键菜单：「立即播放」与「查看详情」。
Future<String?> showDesktopCardMenu(
  BuildContext context,
  Offset position, {
  String? playLabel,
  String? detailLabel,
}) {
  final t = Translations.of(context);
  return showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      position.dx,
      position.dy,
      position.dx,
      position.dy,
    ),
    items: [
      PopupMenuItem<String>(
        value: DesktopCardMenuAction.play,
        child: Text(playLabel ?? t.desktop.playNow),
      ),
      PopupMenuItem<String>(
        value: DesktopCardMenuAction.detail,
        child: Text(detailLabel ?? desktopViewDetailsLabel(context)),
      ),
    ],
  );
}

/// 处理卡片右键菜单结果；调用方传入两个动作回调。
Future<void> handleDesktopCardSecondaryTap(
  BuildContext context,
  Offset position, {
  VoidCallback? onPlayNow,
  VoidCallback? onShowDetail,
}) async {
  final action = await showDesktopCardMenu(context, position);
  if (!context.mounted) return;
  switch (action) {
    case DesktopCardMenuAction.play:
      onPlayNow?.call();
    case DesktopCardMenuAction.detail:
      onShowDetail?.call();
  }
}

/// 桌面列表项：左侧竖版封面 + 右侧标题/元信息，适合宽屏高密度列表。
///
/// 提供 [onPlayNow] / [onShowDetail] 后，右键可弹出「立即播放 / 查看详情」
/// 菜单，同时保留原左键行为，并以 [Tooltip] 提示鼠标右键手势。
class VideoTile extends StatelessWidget {
  const VideoTile({
    required this.title,
    required this.coverUrl,
    this.subtitle,
    this.badge,
    this.selected = false,
    this.onTap,
    this.onPlayNow,
    this.onShowDetail,
    super.key,
  });

  final String title;
  final String coverUrl;
  final String? subtitle;
  final String? badge;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onPlayNow;
  final VoidCallback? onShowDetail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget tile = Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.6)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 62,
                  height: 84,
                  child: CoverImage(
                    url: coverUrl,
                    memCacheWidth: 186,
                    memCacheHeight: 252,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.35,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (onPlayNow == null && onShowDetail == null) return tile;
    final t = Translations.of(context);
    return Tooltip(
      message: t.desktop.mouseCardMenu,
      child: GestureDetector(
        onSecondaryTapUp: (details) => handleDesktopCardSecondaryTap(
          context,
          details.globalPosition,
          onPlayNow: onPlayNow,
          onShowDetail: onShowDetail,
        ),
        child: tile,
      ),
    );
  }
}

/// 详情列统一顶部栏：返回按钮 + 标题 + 可选右侧操作。
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    required this.title,
    required this.onBack,
    this.trailing,
    super.key,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            IconButton(
              tooltip: t.desktop.back,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 网格海报卡片：竖版封面 + 标题 + 可选副标题 / 徽标，带选中态。
class PosterGridCard extends StatelessWidget {
  const PosterGridCard({
    required this.title,
    required this.cover,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.selected = false,
    super.key,
  });

  final String title;
  final String cover;
  final VoidCallback onTap;
  final String? subtitle;
  final String? badge;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.45)
          : scheme.surfaceContainerLow,
      borderRadius: selected ? null : BorderRadius.circular(10),
      shape: selected
          ? RoundedRectangleBorder(
              side: BorderSide(color: scheme.primary, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 封面占满除标题外的剩余高度，避免固定 AspectRatio 与标题行数叠加溢出网格单元。
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverImage(url: cover, memCacheWidth: 320),
                    if (badge != null && badge!.isNotEmpty)
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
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
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

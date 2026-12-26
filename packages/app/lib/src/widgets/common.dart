import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_l10n/hg_l10n.dart';

import 'cover_cache_manager.dart';
import 'cover_provider.dart';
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
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HgIcon(HgIcons.error, size: 48, color: color),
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

/// 空态（可选重试按钮，如信息流因网络抖动加载为空时）
class EmptyView extends StatelessWidget {
  const EmptyView({this.onRetry, super.key});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HgIcon(HgIcons.empty, size: 48, color: color),
          const SizedBox(height: 12),
          Text(t.common.empty),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(t.common.retry)),
          ],
        ],
      ),
    );
  }
}

/// 按当前语言输出紧凑计数（中文「1.2万 / 1.3亿」，英文「12K / 130M」）。
String formatCompactCount(BuildContext context, int value) {
  try {
    final locale = Localizations.localeOf(context).toString();
    return NumberFormat.compact(locale: locale).format(value);
  } catch (_) {
    return '$value';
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
    this.useOldImageOnUrlChange = true,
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

  /// URL 变化时是否暂留旧图；全屏播放器封面应设为 false，避免新视频加载期间
  /// 透出上一部作品的封面（不同长宽比会被裁切/拉伸，出现「先变形后正常」）。
  final bool useOldImageOnUrlChange;

  @override
  State<CoverImage> createState() => _CoverImageState();
}

class _CoverImageState extends State<CoverImage> {
  static const int _maxRetries = 3;
  static const Duration _recoveryTick = Duration(seconds: 12);

  /// 全 App 共享一次网络状态订阅 + 周期心跳，避免列表中每张失败图片各自订阅；
  /// 无失败图片监听时自动释放，避免常驻 Timer。
  static final StreamController<void> _recoveryController =
      StreamController<void>.broadcast();
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  static StreamSubscription<void>? _periodicSub;
  static int _recoveryListeners = 0;
  static bool _lastOnline = false;

  static void _ensureRecoveryListeners() {
    if (_periodicSub != null) return;
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen(
        (results) {
          final online = results.any((r) => r != ConnectivityResult.none);
          if (online && !_lastOnline) _recoveryController.add(null);
          _lastOnline = online;
        },
        onError: (_) {},
      );
    } catch (_) {
      // 平台不支持网络状态监听时仍由周期心跳兜底
    }
    _periodicSub = Stream<void>.periodic(_recoveryTick).listen(
      (_) => _recoveryController.add(null),
    );
  }

  Timer? _retryTimer;
  int _retryCount = 0;
  int _retryGeneration = 0;
  int _failedGeneration = -1;
  bool _hasFailed = false;
  DateTime? _lastErrorAt;
  StreamSubscription<void>? _recoverySub;

  @override
  void didUpdateWidget(covariant CoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _cancelRetry();
      _retryCount = 0;
      _hasFailed = false;
      _stopRecoveryListening();
    }
  }

  @override
  void dispose() {
    _cancelRetry();
    _stopRecoveryListening();
    super.dispose();
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _listenRecovery() {
    if (_recoverySub != null) return;
    _ensureRecoveryListeners();
    _recoveryListeners++;
    _recoverySub = _recoveryController.stream.listen((_) {
      if (!mounted || !_hasFailed || _retryTimer != null) return;
      final last = _lastErrorAt;
      if (last == null || DateTime.now().difference(last) >= _recoveryTick) {
        // 最近一个心跳周期内未再报错，说明已成功加载，停止监听
        _hasFailed = false;
        _stopRecoveryListening();
        return;
      }
      _retryCount = 0;
      _reload();
    });
  }

  void _stopRecoveryListening() {
    if (_recoverySub == null) return;
    _recoverySub!.cancel();
    _recoverySub = null;
    _recoveryListeners--;
    if (_recoveryListeners <= 0) {
      _recoveryListeners = 0;
      _connectivitySub?.cancel();
      _connectivitySub = null;
      _periodicSub?.cancel();
      _periodicSub = null;
      _lastOnline = false;
    }
  }

  void _onLoadError(Object error) {
    if (!mounted || _failedGeneration == _retryGeneration) return;
    _failedGeneration = _retryGeneration;
    _hasFailed = true;
    _lastErrorAt = DateTime.now();
    _listenRecovery();
    // 无论错误来自网络还是解码，都剔除可能存在的坏缓存，保证重试重新下载
    unawaited(HgCoverStore.invalidate(widget.url));
    if (_retryCount < _maxRetries) _scheduleRetry();
  }

  void _scheduleRetry() {
    _cancelRetry();
    _retryCount++;
    _retryTimer = Timer(Duration(milliseconds: 300 * _retryCount), () {
      _retryTimer = null;
      if (!mounted) return;
      _reload();
    });
  }

  void _reload() {
    if (!mounted || widget.url.isEmpty) return;
    _cancelRetry();
    setState(() => _retryGeneration++);
  }

  Future<void> _retryNow() async {
    _retryCount = 0;
    await HgCoverStore.invalidate(widget.url);
    _reload();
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
      useOldImageOnUrlChange: widget.useOldImageOnUrlChange,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      placeholder: (context, _) =>
          HgPlaceholder.cover(tint: widget.placeholderColor),
      errorWidget: (context, _, __) => GestureDetector(
        onTap: () => unawaited(_retryNow()),
        child: HgPlaceholder.cover(
          tint: widget.placeholderColor,
          showError: _retryCount >= _maxRetries,
        ),
      ),
      errorListener: _onLoadError,
    );
  }
}

/// 胶囊筛选标签（分类 / 榜单 / 选集统一使用）
///
/// 选中：品牌红底白字；未选中：浅灰底深字 + 细描边，去掉 Material 默认勾选图标。
class FilterPill extends StatelessWidget {
  const FilterPill({
    required this.label,
    required this.selected,
    this.onTap,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? scheme.primary
        : (isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow);
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Opacity(
      opacity: enabled ? 1 : 0.38,
      child: Material(
        color: bg,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: selected || isDark
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant, width: 0.8),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: fg,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 顶部搜索入口胶囊（首页 / 发现页统一入口）
class SearchEntry extends StatelessWidget {
  const SearchEntry({required this.hint, required this.onTap, super.key});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                HgIcon(
                  HgIcons.search,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: scheme.onSurfaceVariant,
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

/// 分区标题（左对齐粗标题 + 右侧「更多 ›」纯文字入口）
class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.onMore, super.key});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.1,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (onMore != null)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onMore,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.home.more,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 1),
                    HgIcon(
                      HgIcons.chevronRight,
                      size: 16,
                      color: scheme.onSurfaceVariant,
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

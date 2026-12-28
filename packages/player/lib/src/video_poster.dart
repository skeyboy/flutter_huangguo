import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'video_poster_cache.dart';

/// 视频自身 poster / 关键帧展示控件。
///
/// 使用方式（替代页面里的剧集封面 `CoverImage`）：
/// ```dart
/// VideoPoster(
///   videoUrl: originPlayUrl,
///   mediaId: videoId,
///   episode: ep,
///   fit: BoxFit.cover,
/// )
/// ```
/// - 内存缓存命中时首帧即可显示，不经过加载态；
/// - 未命中时按「自带 poster URL → 视频关键帧」异步获取并写入两级缓存；
/// - 无可用 poster / 超时 / 失败时显示纯黑，绝不回退到剧集封面；
/// - [enabled] 为 false 时只展示已有内存缓存，不主动发起解码（适合离屏项），
///   避免快速滑动时多条预取同时拉起解码器。
///
/// 也可作为 [HgVideoView.poster] 传入，由 [HgVideoView] 在真实首帧到达后
/// 淡出该 poster。
class VideoPoster extends StatefulWidget {
  const VideoPoster({
    super.key,
    required this.videoUrl,
    this.mediaId,
    this.episode,
    this.posterUrl,
    this.cache,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.enabled = true,
    this.fallbackColor = const Color(0xFF000000),
    this.imageBuilder,
  });

  /// 视频播放地址（建议传接口原始地址，避免本地代理地址导致缓存 key 漂移）。
  final String videoUrl;

  /// 作品 ID，与 [episode] 一起进入缓存 key。
  final String? mediaId;

  /// 集数，保证同剧不同集各自缓存独立 poster。
  final int? episode;

  /// 接口/媒体元数据直接提供的视频自带 poster 地址（可选）。
  final String? posterUrl;

  /// 自定义缓存实例；默认使用 [VideoPosterCache.instance]。
  final VideoPosterCache? cache;

  final BoxFit fit;
  final Alignment alignment;

  /// 是否允许在未命中时发起 poster 获取（离屏项可设为 false）。
  final bool enabled;

  /// 无 poster 时的兜底底色，默认纯黑。
  final Color fallbackColor;

  /// 自定义图片渲染；默认使用 [Image.memory]。测试中可注入无解码占位控件。
  final Widget Function(Uint8List bytes, BoxFit fit, Alignment alignment)?
      imageBuilder;

  @override
  State<VideoPoster> createState() => _VideoPosterState();
}

class _VideoPosterState extends State<VideoPoster> {
  Uint8List? _bytes;
  String? _key;
  int _token = 0;

  VideoPosterCache get _cache => widget.cache ?? VideoPosterCache.instance;

  @override
  void initState() {
    super.initState();
    _bind(load: widget.enabled);
  }

  @override
  void didUpdateWidget(covariant VideoPoster oldWidget) {
    super.didUpdateWidget(oldWidget);
    final urlChanged = oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.mediaId != widget.mediaId ||
        oldWidget.episode != widget.episode ||
        oldWidget.posterUrl != widget.posterUrl ||
        oldWidget.cache != widget.cache;
    if (urlChanged) {
      _bind(load: widget.enabled);
    } else if (widget.enabled && !oldWidget.enabled && _bytes == null) {
      _load();
    }
  }

  void _bind({required bool load}) {
    _token++;
    _key = VideoPosterCache.keyFor(
      widget.videoUrl,
      mediaId: widget.mediaId,
      episode: widget.episode,
    );
    _bytes = _cache.peekByKey(_key!);
    if (load && _bytes == null) _load();
  }

  Future<void> _load() async {
    final token = _token;
    final key = _key;
    final cache = _cache;
    if (key == null || widget.videoUrl.trim().isEmpty) return;
    final bytes = await cache.getByKey(
      key,
      videoUrl: widget.videoUrl,
      posterUrl: widget.posterUrl,
    );
    if (!mounted || token != _token || bytes == null) return;
    setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) return ColoredBox(color: widget.fallbackColor);
    final builder = widget.imageBuilder;
    if (builder != null) return builder(bytes, widget.fit, widget.alignment);
    return Image.memory(
      bytes,
      fit: widget.fit,
      alignment: widget.alignment,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      isAntiAlias: true,
    );
  }
}

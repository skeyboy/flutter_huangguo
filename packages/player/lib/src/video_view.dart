import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'player_service.dart';

/// 视频画面控件（media_kit_video）
class HgVideoView extends StatefulWidget {
  const HgVideoView({
    super.key,
    required this.service,
    this.aspectRatio,
    this.fit = BoxFit.contain,
  });

  final PlayerService service;
  final double? aspectRatio;
  final BoxFit fit;

  @override
  State<HgVideoView> createState() => _HgVideoViewState();
}

class _HgVideoViewState extends State<HgVideoView> {
  late final VideoController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoController(widget.service.player);
  }

  @override
  Widget build(BuildContext context) {
    return Video(
      controller: _controller,
      fit: widget.fit,
      aspectRatio: widget.aspectRatio,
      // 关闭 media_kit 内置控制层，避免播放/快进按钮常驻遮挡画面；
      // 控制交互统一由外层页面自行绘制。
      controls: NoVideoControls,
    );
  }
}

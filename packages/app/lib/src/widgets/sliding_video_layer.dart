import 'package:material_ui/material_ui.dart';

/// 随 PageView 竖向滑动而移动的视频画面层。
///
/// [PlayerService] 是全局单例，同一时刻只应存在一个视频画面实例；
/// 将其置于 PageView 之上，按 `activeIndex * viewportHeight - offset`
/// 位移，即可精确贴合当前页，随手势上下连贯移动（而不是悬浮不动）。
/// [visible] 为 false 时淡出透明，露出下层 PageView item 的封面 poster；
/// 首帧 masking 由 `HgVideoView` 内部叠加的 poster 承担，避免黑屏与跳动。
class SlidingVideoLayer extends StatelessWidget {
  const SlidingVideoLayer({
    super.key,
    required this.controller,
    required this.activeIndex,
    required this.video,
    this.visible = true,
    this.fadeDuration = const Duration(milliseconds: 180),
    this.overlay,
  });

  final PageController controller;
  final int activeIndex;
  final Widget video;
  final bool visible;
  final Duration fadeDuration;

  /// 与视频画面同位移的交互层（如右侧竖向互动栏）。
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportHeight = constraints.maxHeight.isFinite &&
                  constraints.maxHeight > 0
              ? constraints.maxHeight
              : MediaQuery.sizeOf(context).height;
          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final offset = controller.hasClients ? controller.offset : 0.0;
              final dy = activeIndex * viewportHeight - offset;
              return Transform.translate(
                offset: Offset(0, dy),
                child: child,
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: visible ? 1 : 0,
                    duration: fadeDuration,
                    child: SizedBox.expand(child: video),
                  ),
                ),
                if (overlay != null) Positioned.fill(child: overlay!),
              ],
            ),
          );
        },
      ),
    );
  }
}

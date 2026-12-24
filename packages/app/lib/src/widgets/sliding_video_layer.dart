import 'package:material_ui/material_ui.dart';

/// 随 PageView 竖向滑动而移动的视频画面层。
///
/// 层级约定（由下到上）：
/// 1. `PageView` 每一项自身的封面/占位（负责加载中、切页过渡时的铺底，属于项目内部底层）；
/// 2. 本层：只承载真实视频画面 `[video]` 与可选的互动 `[overlay]`，随手势位移；
/// 3. 页面固定在顶/底部的控制层（由页面放在本层之后）。
///
/// [video] 在首帧确认前应保持透明（例如 `HgVideoView` 不传 `poster` 时内部
/// `Opacity(0)`），这样加载封面留在 `PageView` 项目内部，不会因本层位于
/// `PageView` 之上而遮挡页面自身的渐变、加载指示器等元素。
///
/// 位移用 `ClipRect` 裁切在当前可视区域：滑动或越界偏移时不会逃逸到相邻页面
/// 或固定控制层之上。`visible` 为 false 时淡出透明，露出下层项目封面。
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
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportHeight =
                constraints.maxHeight.isFinite && constraints.maxHeight > 0
                ? constraints.maxHeight
                : MediaQuery.sizeOf(context).height;
            return AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                final offset = controller.hasClients ? controller.offset : 0.0;
                final dy = activeIndex * viewportHeight - offset;
                return Transform.translate(offset: Offset(0, dy), child: child);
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
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

/// 刷短剧竖屏翻页物理：滑动超过 25% 屏高，或松手速度绝对值超过 800px/s
/// 即切到相邻一集，否则回弹到当前集。
///
/// 与默认 [PageScrollPhysics] 的区别：默认只看速度方向（极小速度也会翻页）
/// 且无速度时按 50% 屏高判定，刷短剧场景需要更轻的 25% 位移阈值，
/// 同时避免轻微抖动误切集。
class ShortDramaPagePhysics extends ScrollPhysics {
  const ShortDramaPagePhysics({super.parent});

  /// 触发切集的最小位移占比（相对一屏高度）
  static const double swipeThreshold = 0.25;

  /// 触发切集的最小松手速度（逻辑像素/秒）
  static const double flingVelocity = 800;

  @override
  ShortDramaPagePhysics applyTo(ScrollPhysics? ancestor) {
    return ShortDramaPagePhysics(parent: buildParent(ancestor));
  }

  /// 计算松手后应停靠的像素位置（目标页 * 视口高度）。
  double targetPixels(ScrollMetrics position, double velocity) {
    final viewport = position.viewportDimension;
    if (viewport <= 0) return position.pixels;
    final page = position.pixels / viewport;
    final base = page.floorToDouble();
    final fraction = page - base;
    double targetPage;
    if (velocity > flingVelocity) {
      targetPage = base + 1;
    } else if (velocity < -flingVelocity) {
      targetPage = base;
    } else if (fraction >= swipeThreshold) {
      targetPage = base + 1;
    } else {
      targetPage = base;
    }
    final minPage = position.minScrollExtent / viewport;
    final maxPage = position.maxScrollExtent / viewport;
    targetPage = targetPage.clamp(minPage, maxPage);
    return targetPage * viewport;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // 越界且未朝边界内运动时交给父类做回弹
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final target = targetPixels(position, velocity);
    if ((target - position.pixels).abs() < tolerance.distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}

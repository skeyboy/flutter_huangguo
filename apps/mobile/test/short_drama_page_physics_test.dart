import 'package:flutter_test/flutter_test.dart';
import 'package:hg_mobile/src/features/player/short_drama_page_physics.dart';
import 'package:material_ui/material_ui.dart';

ScrollMetrics _metrics(double pixels, {double viewport = 800}) {
  return FixedScrollMetrics(
    minScrollExtent: 0,
    maxScrollExtent: viewport * 4,
    pixels: pixels,
    viewportDimension: viewport,
    axisDirection: AxisDirection.down,
    devicePixelRatio: 1,
  );
}

void main() {
  const physics = ShortDramaPagePhysics(parent: PageScrollPhysics());

  test('位移不足 25% 屏高且无速度时回弹当前集', () {
    expect(physics.simulateTarget(_metrics(800 * 0.20), 0), 0);
  });

  test('位移超过 25% 屏高时切到下一集', () {
    expect(physics.simulateTarget(_metrics(800 * 0.26), 0), 800);
  });

  test('位移很小但松手速度超过 800px/s 也切到下一集', () {
    expect(physics.simulateTarget(_metrics(800 * 0.05), 900), 800);
  });

  test('反向快滑从下一集回到上一集', () {
    expect(physics.simulateTarget(_metrics(800 * 1.9), -900), 800);
  });

  test('速度恰好等于阈值且位移不足时不切集', () {
    expect(physics.simulateTarget(_metrics(800 * 0.24), 800), 0);
  });

  test('首尾边界不会越界', () {
    // 第一页继续向前快滑、最后一页继续向后快滑都停在原页
    expect(physics.simulateTarget(_metrics(0), -2000), 0);
    expect(physics.simulateTarget(_metrics(800 * 4), 2000), 3200);
    // 第一页向后快滑切到下一集；已离开上一集时反向快滑回到上一集
    expect(physics.simulateTarget(_metrics(0), 2000), 800);
    expect(physics.simulateTarget(_metrics(800 * 3.99), -2000), 2400);
  });
}

extension on ShortDramaPagePhysics {
  double simulateTarget(ScrollMetrics metrics, double velocity) =>
      targetPixels(metrics, velocity);
}

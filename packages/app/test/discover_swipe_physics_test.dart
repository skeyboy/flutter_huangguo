import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_app/src/features/discover/discover_page.dart';

FixedScrollMetrics _metrics(double pixels, {double viewport = 400}) {
  return FixedScrollMetrics(
    minScrollExtent: 0,
    maxScrollExtent: viewport * 2,
    pixels: pixels,
    viewportDimension: viewport,
    axisDirection: AxisDirection.right,
    devicePixelRatio: 1,
  );
}

void main() {
  test('单次快速拖拽最多跨越一个页面', () {
    final limit = GesturePageLimit();
    final physics = SinglePagePerGesturePhysics(
      parent: const ClampingScrollPhysics(),
      limit: limit,
    );

    // 从最右侧第 2 页（潜力榜）快速右滑，试图一次跨过 2 个视口
    var pixels = 800.0;
    final offset = physics.applyPhysicsToUserOffset(_metrics(pixels), 900);
    pixels -= offset;

    expect(pixels, 400.0);
  });

  test('同一次手势多次拖拽更新累计上限仍为一页', () {
    final limit = GesturePageLimit();
    final physics = SinglePagePerGesturePhysics(
      parent: const ClampingScrollPhysics(),
      limit: limit,
    );

    var pixels = 800.0;
    for (final delta in [150.0, 200.0, 250.0, 100.0]) {
      pixels -= physics.applyPhysicsToUserOffset(_metrics(pixels), delta);
    }

    expect(pixels, 400.0);
  });

  test('新手势开始后重置起点，可继续逐页滑动', () {
    final limit = GesturePageLimit();
    final physics = SinglePagePerGesturePhysics(
      parent: const ClampingScrollPhysics(),
      limit: limit,
    );

    var pixels = 800.0;
    pixels -= physics.applyPhysicsToUserOffset(_metrics(pixels), 900);
    expect(pixels, 400.0);

    resetGesturePageLimit(
      ScrollStartNotification(metrics: _metrics(pixels), context: null),
      limit,
    );
    pixels -= physics.applyPhysicsToUserOffset(_metrics(pixels), 600);
    expect(pixels, 0.0);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_mobile/src/features/discover/discover_page.dart';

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

ScrollStartNotification _start(double pixels) =>
    ScrollStartNotification(metrics: _metrics(pixels), context: null);

ScrollUpdateNotification _update(
  double pixels,
  double delta,
  BuildContext context,
) =>
    ScrollUpdateNotification(
      metrics: _metrics(pixels),
      context: context,
      scrollDelta: delta,
    );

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

    limit.onNotification(_start(pixels));
    pixels -= physics.applyPhysicsToUserOffset(_metrics(pixels), 600);
    expect(pixels, 0.0);
  });

  testWidgets('滑到边界的同一手势内不允许切换外层 Tab，新手势在边界可切换',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(home: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      })),
    );
    final limit = GesturePageLimit();
    limit.onNotification(_start(400));
    // 新手势把内层从第 1 页滑到第 0 页边界
    limit.onNotification(_update(300, 100, context));
    limit.onNotification(_update(0, 300, context));
    expect(limit.canSwitchOuterTab, isFalse);

    // 新手势在边界直接过滚动
    limit.onNotification(_start(0));
    expect(limit.canSwitchOuterTab, isTrue);
  });
}

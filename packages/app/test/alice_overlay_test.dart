// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fmaterial;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/src/services/alice_overlay.dart';
import '../lib/src/services/alice_service.dart';

Widget _buildHome(VoidCallback onTap) {
  return MaterialApp(
    home: AliceOverlay(
      child: Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: onTap,
            child: const Text('home'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Alice 覆盖层未打开检查页时不拦截主界面点击', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_buildHome(() => taps++));
    await tester.pumpAndSettle();

    await tester.tap(find.text('home'));
    await tester.pump();

    expect(taps, 1);
    expect(find.byType(AliceOverlay), findsOneWidget);
  });

  testWidgets('Alice 检查页打开后拦截底层交互，关闭后恢复穿透', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_buildHome(() => taps++));
    await tester.pumpAndSettle();

    // 模拟 AliceCore.push：通过同一 navigatorKey 推入检查页（flutter_alice 基于 flutter/material）
    AliceService.navigatorKey.currentState!.push(
      fmaterial.MaterialPageRoute<void>(
        builder: (routeContext) => fmaterial.Scaffold(
          appBar: fmaterial.AppBar(title: const fmaterial.Text('alice-page')),
          body: fmaterial.Center(
            child: fmaterial.ElevatedButton(
              onPressed: () => fmaterial.Navigator.of(routeContext).pop(),
              child: const fmaterial.Text('alice-close'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // AppBar 等 Flutter Material 组件需要能拿到 MaterialLocalizations
    expect(tester.takeException(), isNull);
    expect(find.text('alice-page'), findsOneWidget);
    // 检查页打开时底层主界面不可交互
    await tester.tap(find.text('home'), warnIfMissed: false);
    await tester.pump();
    expect(taps, 0);

    // 检查页按钮正常响应并关闭
    await tester.tap(find.text('alice-close'));
    await tester.pumpAndSettle();
    expect(find.text('alice-page'), findsNothing);

    // 关闭后主界面恢复交互
    await tester.tap(find.text('home'));
    await tester.pump();
    expect(taps, 1);
  });
}

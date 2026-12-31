import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/shell/double_back_exit.dart';
import '../lib/src/features/shell/main_shell_page.dart';

Future<TokenStore> _makeStore({bool suppressed = false}) async {
  SharedPreferences.setMockInitialValues(
    suppressed ? {'hg_exit_hint_suppressed': true} : {},
  );
  final prefs = await SharedPreferences.getInstance();
  return TokenStore(const FlutterSecureStorage(), prefs);
}

Widget _wrap(Widget child) => TranslationProvider(
      child: MaterialApp(
        home: Scaffold(body: child),
      ),
    );

/// 模拟 Android 系统返回键（由 WidgetsApp 分发给最顶层路由的 PopScope）。
Future<void> _sendSystemBack(WidgetTester tester) async {
  await TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
    (_) {},
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('首页首次返回弹说明框，勾选不再提示后仅 Toast，连按两次才退出',
      (tester) async {
    final store = await _makeStore();
    var now = DateTime(2026, 12, 31, 12);
    var exitCount = 0;
    final controller = DoubleBackExitController(
      store: store,
      now: () => now,
      exitApp: () async => exitCount++,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(controller.handleBack(context)),
            child: const Text('back'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byKey(const Key('exit-hint-dont-show-again')), findsOneWidget);
    expect(exitCount, 0);

    // 勾选「不再提示」后持久化
    await tester.tap(find.byKey(const Key('exit-hint-dont-show-again')));
    await tester.pump();
    expect(store.exitHintSuppressed, isTrue);
    await tester.tap(find.byKey(const Key('exit-hint-ok')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsNothing);

    // 窗口内第二次返回 → 退出；不再弹模态框
    now = now.add(const Duration(milliseconds: 900));
    await tester.tap(find.text('back'));
    await tester.pump();
    expect(exitCount, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('勾选不再提示后首次仅 Toast，短时间内第二次退出', (tester) async {
    final store = await _makeStore(suppressed: true);
    var now = DateTime(2026, 12, 31, 12);
    var exitCount = 0;
    final controller = DoubleBackExitController(
      store: store,
      now: () => now,
      exitApp: () async => exitCount++,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(controller.handleBack(context)),
            child: const Text('back'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('back'));
    await tester.pump();
    expect(find.byKey(const Key('exit-again-toast')), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(exitCount, 0);

    now = now.add(const Duration(seconds: 1));
    await tester.tap(find.text('back'));
    await tester.pump();
    expect(exitCount, 1);
  });

  testWidgets('超过双击窗口后重新提示，不直接退出', (tester) async {
    final store = await _makeStore(suppressed: true);
    var now = DateTime(2026, 12, 31, 12);
    var exitCount = 0;
    final controller = DoubleBackExitController(
      store: store,
      now: () => now,
      exitApp: () async => exitCount++,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(controller.handleBack(context)),
            child: const Text('back'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('back'));
    await tester.pump();
    expect(exitCount, 0);

    // 超过 2 秒窗口且计时器已冲刷
    now = now.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 2));
    expect(controller.inDoubleBackWindow, isFalse);

    await tester.tap(find.text('back'));
    await tester.pump();
    expect(exitCount, 0);
    expect(find.byKey(const Key('exit-again-toast')), findsOneWidget);
  });

  testWidgets('说明弹窗打开期间连按返回直接退出', (tester) async {
    final store = await _makeStore();
    var now = DateTime(2026, 12, 31, 12);
    var exitCount = 0;
    final controller = DoubleBackExitController(
      store: store,
      now: () => now,
      exitApp: () async => exitCount++,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => unawaited(controller.handleBack(context)),
            child: const Text('back'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);

    now = now.add(const Duration(milliseconds: 800));
    await _sendSystemBack(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(exitCount, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('ShellBackGate 首页拦截系统返回，其他 Tab 放行', (tester) async {
    final store = await _makeStore(suppressed: true);
    var exitCount = 0;
    var swipeExitCount = 0;
    final controller = DoubleBackExitController(
      store: store,
      exitApp: () async => exitCount++,
    );
    addTearDown(controller.dispose);

    var onHome = true;
    StateSetter? rebuildGate;
    var homeBackCount = 0;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            rebuildGate = setState;
            return ShellBackGate(
            onSwipe: false,
            onExitSwipe: () => swipeExitCount++,
            onHome: onHome,
            onHomeBack: () {
              homeBackCount++;
              unawaited(controller.handleBack(context));
            },
            child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );

    await _sendSystemBack(tester);
    expect(homeBackCount, 1);
    expect(exitCount, 0);
    expect(find.byKey(const Key('exit-again-toast')), findsOneWidget);
    expect(swipeExitCount, 0);

    // 非首页：闸口放行（不进入首页双击逻辑）
    rebuildGate?.call(() => onHome = false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await _sendSystemBack(tester);
    expect(homeBackCount, 1);
    expect(exitCount, 0);
  });
}

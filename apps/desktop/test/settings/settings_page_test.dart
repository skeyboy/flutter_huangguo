import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_desktop/src/features/settings/settings_page.dart';
import 'package:hg_desktop/src/widgets/desktop_shortcuts.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_desktop_repo.dart';

class _FakeEndpoints extends EndpointResolver {
  _FakeEndpoints(super.config, super.store, this.items);

  final List<EndpointLatency> items;
  final List<String> switched = <String>[];
  int reprobeCalls = 0;

  @override
  List<EndpointLatency> get latencies => items;

  @override
  Future<void> switchTo(String base) async {
    switched.add(base);
    await super.switchTo(base);
  }

  @override
  Future<String> forceReprobe() async {
    reprobeCalls++;
    return 'https://a.example.com';
  }
}

Future<void> _pumpSettings(
  WidgetTester tester, {
  Size size = const Size(1000, 2600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const SettingsPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('自动连播开关读取并写回 TokenStore 共享偏好', (tester) async {
    final deps = await registerDesktopTestDeps(
      prefsValues: {'hg_auto_play_next': false},
    );
    await _pumpSettings(tester, size: const Size(1000, 1000));

    Switch switchOf() => tester.widget<Switch>(
          find.descendant(
            of: find.byKey(DesktopSettingsKeys.autoPlayNext),
            matching: find.byType(Switch),
          ),
        );
    expect(switchOf().value, isFalse);
    expect(deps.store.autoPlayNext, isFalse);

    await tester.tap(
      find.descendant(
        of: find.byKey(DesktopSettingsKeys.autoPlayNext),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();

    expect(deps.store.autoPlayNext, isTrue);
    expect(deps.prefs.getBool('hg_auto_play_next'), isTrue);
    expect(switchOf().value, isTrue);

    // 再次点击关闭
    await tester.tap(
      find.descendant(
        of: find.byKey(DesktopSettingsKeys.autoPlayNext),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();
    expect(deps.store.autoPlayNext, isFalse);
    expect(deps.prefs.getBool('hg_auto_play_next'), isFalse);
  });

  testWidgets('「键盘与鼠标」区块展示完整快捷键与鼠标手势表', (tester) async {
    await registerDesktopTestDeps();
    await _pumpSettings(tester);

    expect(find.byKey(DesktopSettingsKeys.shortcuts), findsOneWidget);
    expect(find.text('键盘与鼠标'), findsWidgets);

    for (final key in [
      'Space',
      '← / →',
      '↑ / ↓',
      'F',
      'Esc',
      '[ / ]',
      'M',
      'N / P',
      '?',
      'Ctrl/Cmd+K',
      'Ctrl/Cmd+,',
      '1 ~ 4',
      'Alt+← / →',
    ]) {
      expect(find.text(key), findsWidgets, reason: '缺少按键 $key');
    }
    for (final label in [
      '播放 / 暂停',
      '快退 / 快进 10 秒',
      '音量增减',
      '全屏切换',
      '返回 / 退出播放',
      '倍速',
      '静音',
      '下一集 / 上一集',
      '快捷键说明',
      '聚焦搜索',
      '打开设置',
      '切换侧栏',
      '切换顶部标签',
      '双击画面播放/暂停，双击左右侧快退/快进',
      '滚轮调节音量',
      '右键卡片可播放或查看详情',
    ]) {
      expect(find.text(label), findsWidgets, reason: '缺少说明 $label');
    }

    // 点击「快捷键说明」打开同一份表的弹窗
    await tester.tap(find.byKey(DesktopSettingsKeys.helpButton));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(DesktopShortcutsTable), findsNWidgets(2));
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('切换线路弹窗展示当前站点与延迟，切换后更新配置并提示', (tester) async {
    final deps = await registerDesktopTestDeps();
    const baseA = 'https://a.example.com';
    const baseB = 'https://b.example.com';
    deps.config.baseUrl = baseA;
    final fake = _FakeEndpoints(deps.config, deps.store, const [
      EndpointLatency(url: baseA, ms: 120, ok: true),
      EndpointLatency(url: baseB, ms: 900, ok: true),
    ]);
    await GetIt.I.unregister<EndpointResolver>();
    GetIt.I.registerSingleton<EndpointResolver>(fake);

    await _pumpSettings(tester, size: const Size(1000, 1200));
    expect(find.text('a.example.com · 120毫秒'), findsOneWidget);

    await tester.tap(find.byKey(DesktopSettingsKeys.switchLine));
    await tester.pumpAndSettle();
    expect(find.byKey(DesktopSettingsKeys.lineDialog), findsOneWidget);
    expect(find.byKey(DesktopSettingsKeys.lineTile(baseA)), findsOneWidget);
    expect(find.byKey(DesktopSettingsKeys.lineTile(baseB)), findsOneWidget);

    await tester.tap(find.byKey(DesktopSettingsKeys.lineTile(baseB)));
    await tester.pumpAndSettle();

    expect(fake.switched, [baseB]);
    expect(deps.config.baseUrl, baseB);
    expect(find.byKey(DesktopSettingsKeys.lineDialog), findsNothing);
    expect(find.text('已切换线路'), findsOneWidget);
  });

  testWidgets('EndpointResolver 未注册时打开切换线路安全降级不崩溃', (tester) async {
    final deps = await registerDesktopTestDeps();
    await GetIt.I.unregister<EndpointResolver>();
    await _pumpSettings(tester, size: const Size(1000, 1200));

    await tester.tap(find.byKey(DesktopSettingsKeys.switchLine));
    await tester.pumpAndSettle();

    expect(find.byKey(DesktopSettingsKeys.lineDialog), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(deps.config.baseUrl, isNotEmpty);
  });
}

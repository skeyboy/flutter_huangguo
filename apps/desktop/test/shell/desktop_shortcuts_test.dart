import 'package:auto_route/auto_route.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_desktop/src/features/browse/browse_list_page.dart';
import 'package:hg_desktop/src/features/browse/topics_page.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_desktop/src/features/settings/settings_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_desktop_repo.dart';

Future<void> _pumpShell(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp.router(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: AppRouter().config(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _sendWithModifier(
  WidgetTester tester,
  LogicalKeyboardKey modifier,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}


/// 测试环境无法直接模拟 LogicalKeyboardKey.question 的物理键，
/// 用 Shift+/ 触发同一快捷键分支（应用同时绑定了 slash + shift）。
Future<void> _sendQuestionMark(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.slash);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.pumpAndSettle();
}

void main() {
  late PageInfo originalPlayerPage;

  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  setUp(() {
    originalPlayerPage = PlayerRoute.page;
    stubPlayerPage((id, ep) => StubPlayerPage(id: id, ep: ep));
  });

  tearDown(() async {
    restorePlayerPage(originalPlayerPage);
    await GetIt.I.reset();
  });

  testWidgets('Ctrl/Cmd+K 切到搜索 Tab 并聚焦搜索框，输入框内单键快捷键不误触发', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData();
    await _pumpShell(tester);

    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.keyK,
    );

    expect(find.text('搜索剧名、标签或作者'), findsOneWidget);
    final primary = FocusManager.instance.primaryFocus;
    expect(primary, isNotNull);
    // 搜索框已获焦（焦点节点位于 EditableText 子树内）
    expect(primary!.hasFocus, isTrue);
    expect(find.byType(TextField), findsOneWidget);

    // 输入框聚焦时按 4 与 ? 不应切换侧栏或弹快捷键说明
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pumpAndSettle();
    expect(find.text('搜索剧名、标签或作者'), findsOneWidget);
    expect(find.byType(SettingsPage), findsNothing);

    await _sendQuestionMark(tester);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Ctrl/Cmd+, 切到设置，1~4 切侧栏 Tab', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData();
    await _pumpShell(tester);

    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.comma,
    );
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byKey(DesktopSettingsKeys.autoPlayNext), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();
    expect(find.byType(BrowseLatestPage), findsNothing);
    expect(find.text('推荐'), findsWidgets);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(find.text('搜索剧名、标签或作者'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    expect(find.text('本地观影档案'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('Alt+←/→ 切换顶部 Tab（推荐/上新/热播/专题）', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData();
    await _pumpShell(tester);

    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowRight,
    );
    expect(find.byType(BrowseLatestPage), findsOneWidget);

    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowRight,
    );
    expect(find.byType(BrowseHotPage), findsOneWidget);

    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowLeft,
    );
    expect(find.byType(BrowseLatestPage), findsOneWidget);

    // 从头向左环绕到「专题精选」
    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowLeft,
    );
    await _sendWithModifier(
      tester,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.arrowLeft,
    );
    expect(find.byType(BrowseTopicsPage), findsOneWidget);
  });

  testWidgets('Esc 清除详情列选择', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData();
    deps.repo.onDetail = (id) async => VideoDetail(
          id: id,
          title: '详情标题',
          episodes: const [EpisodeItem(epNum: 1, status: 1)],
        );
    await _pumpShell(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container
        .read(browseSelectionProvider.notifier)
        .select(const VideoSelection('v1'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoDetailPage), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(VideoDetailPage), findsNothing);
    expect(container.read(browseSelectionProvider), isNull);
  });

  testWidgets('? 弹出快捷键说明对话框', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData();
    await _pumpShell(tester);

    await _sendQuestionMark(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('快捷键说明'), findsWidgets);
    expect(find.text('Ctrl/Cmd+K'), findsWidgets);
    expect(find.text('右键卡片可播放或查看详情'), findsWidgets);

    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('右键卡片弹出菜单：查看详情与立即播放', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onHome = () async => const HomeData(
          original: [
            VideoCard(id: 'v1', title: '卡片·v1', cover: ''),
          ],
        );
    deps.repo.onDetail = (id) async => VideoDetail(
          id: id,
          title: '详情标题',
          episodes: const [EpisodeItem(epNum: 1, status: 1)],
        );
    await _pumpShell(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );

    await tester.tap(find.text('卡片·v1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    final menuPlay = find.descendant(
      of: find.byType(PopupMenuItem<String>),
      matching: find.text('立即播放'),
    );
    expect(menuPlay, findsOneWidget);
    expect(find.text('查看详情'), findsOneWidget);

    await tester.tap(find.text('查看详情'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoDetailPage), findsOneWidget);
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'v1'),
    );

    // 再次右键卡片选择「立即播放」直接以 ep=1 打开播放页
    await tester.tap(find.text('卡片·v1'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(menuPlay);
    await tester.pumpAndSettle();
    expect(find.text('player:v1:1'), findsOneWidget);
  });
}

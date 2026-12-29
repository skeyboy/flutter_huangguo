import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    GetIt.I.registerSingleton<TokenStore>(
      TokenStore(const FlutterSecureStorage(), prefs),
    );
  });

  Widget buildApp() => TranslationProvider(
        child: ProviderScope(
          child: MaterialApp.router(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            routerConfig: AppRouter().config(),
          ),
        ),
      );

  testWidgets('sidebar tabs switch and detail pane is driven by auto_route',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // 左侧 4 个一级 Tab 与右侧 4 个顶部 Tab 均渲染
    expect(find.text('浏览'), findsOneWidget);
    expect(find.text('推荐'), findsWidgets);
    expect(find.text('最近上新'), findsOneWidget);
    expect(find.text('热播榜'), findsOneWidget);
    expect(find.text('专题精选'), findsOneWidget);

    // 顶部 Tab 切换由 auto_route 驱动
    await tester.tap(find.text('最近上新'));
    await tester.pumpAndSettle();

    // 左侧 Sidebar 切到「搜索」
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    expect(find.text('搜索剧名、标签或作者'), findsOneWidget);

    // 选中视频后右侧详情列通过 AutoRouter.declarative 渲染详情路由
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container
        .read(browseSelectionProvider.notifier)
        .select(const VideoSelection('demo-id'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VideoDetailPage), findsOneWidget);
  });
}

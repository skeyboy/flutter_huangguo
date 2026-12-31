import 'package:flutter/foundation.dart' show FlutterError, FlutterErrorDetails;
import 'package:flutter/widgets.dart' show Widget;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart'
    show GlobalMaterialLocalizations, MaterialApp;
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

  testWidgets('sidebar switches between browse, library and settings',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // 默认落在浏览 / 推荐
    expect(find.text('推荐'), findsWidgets);
    expect(find.text('最近上新'), findsOneWidget);

    await tester.tap(find.text('片库'));
    await tester.pumpAndSettle();
    expect(find.text('本地观影档案'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('外观'), findsOneWidget);
    expect(find.text('关于'), findsOneWidget);
    expect(find.text('桌面版 · 1.0.4'), findsOneWidget);

    await tester.tap(find.text('浏览'));
    await tester.pumpAndSettle();
    expect(find.text('最近上新'), findsOneWidget);
  });

  testWidgets('top tabs and declarative detail pane can be opened and closed',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('专题精选'));
    await tester.pumpAndSettle();
    expect(find.text('专题精选'), findsWidgets);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container
        .read(browseSelectionProvider.notifier)
        .select(const VideoSelection('detail-1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VideoDetailPage), findsOneWidget);

    container.read(browseSelectionProvider.notifier).clear();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VideoDetailPage), findsNothing);
  });

  testWidgets('repeated sidebar switches including sqlite-backed library are stable',
      (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    for (final label in ['片库', '浏览', '搜索', '片库', '设置', '浏览']) {
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
      expect(errors, isEmpty, reason: 'switching to $label threw');
    }
  });
}

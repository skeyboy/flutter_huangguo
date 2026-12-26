// flutter_alice 的 aliceTheme 使用 Flutter 原生 ThemeData，与 material_ui 的类型不同
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as alice_material;
import 'package:flutter_alice/alice.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/router/app_router.dart';
import 'src/router/auth_guard.dart';
import 'src/services/alice_service.dart';
import 'src/theme/app_theme.dart';
import 'src/providers/theme_provider.dart';

/// 应用根组件
class HuangguoApp extends ConsumerWidget {
  HuangguoApp({super.key});

  // 缓存路由配置与主题对象，同时保留远端登录路由守卫。
  late final _appRouter = AppRouter(authGuard: AuthGuard(GetIt.I<TokenStore>()));
  late final _routerConfig = _appRouter.config();
  static final _lightTheme = AppTheme.light();
  static final _darkTheme = AppTheme.dark();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    final app = TranslationProvider(
      child: MaterialApp.router(
        title: t.appName,
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: switch (themeMode) {
          ThemeModeChoice.system => ThemeMode.system,
          ThemeModeChoice.light => ThemeMode.light,
          ThemeModeChoice.dark => ThemeMode.dark,
        },
        locale: LocaleSettings.currentLocale.flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _routerConfig,
        builder: (context, child) => MediaQuery(
          // 字号跟随系统，UI 尺寸按屏幕自适应
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.0)),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: AliceService.instance.enabled,
      builder: (_, aliceEnabled, child) {
        if (!aliceEnabled) return child!;
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              // 开启后全屏挂载 Alice 悬浮气泡，点击即可查看 Dio 请求明细
              AliceInspector(
                debug: true,
                navigatorKey: AliceService.navigatorKey,
                child: SizedBox.expand(child: child),
              ),
              // 独立 Navigator 承载 Alice 全屏检查页；基础路由透明且不拦截触摸
              Positioned.fill(
                child: alice_material.Theme(
                  data: aliceTheme,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Localizations(
                      locale: const Locale('en'),
                      delegates: GlobalMaterialLocalizations.delegates,
                      child: Navigator(
                        key: AliceService.navigatorKey,
                        onGenerateRoute: (_) => PageRouteBuilder<void>(
                          pageBuilder: (_, __, ___) => const SizedBox.shrink(),
                          opaque: false,
                          barrierDismissible: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: app,
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/router/app_router.dart';
import 'src/router/auth_guard.dart';
import 'src/services/alice_overlay.dart';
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
        // Android 系统级悬浮球生效时由原生入口接管，App 内不再重复显示气泡
        return ValueListenableBuilder<bool>(
          valueListenable: AliceService.instance.systemOverlayActive,
          builder: (_, systemOverlayActive, _) => AliceOverlay(
            showBubble: !systemOverlayActive,
            child: child!,
          ),
        );
      },
      child: app,
    );
  }
}

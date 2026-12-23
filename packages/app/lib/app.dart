import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as mui;

import 'src/router/app_router.dart';
import 'src/router/auth_guard.dart';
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

    return TranslationProvider(
      child: MaterialApp.router(
        title: t.appName,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: switch (themeMode) {
          ThemeModeChoice.system => ThemeMode.system,
          ThemeModeChoice.light => ThemeMode.light,
          ThemeModeChoice.dark => ThemeMode.dark,
        },
        locale: LocaleSettings.currentLocale.flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: [
          ...GlobalMaterialLocalizations.delegates,
          ...mui.GlobalMaterialLocalizations.delegates,
        ],
        routerConfig: _routerConfig,
        builder: (context, child) => MediaQuery(
          // 字号跟随系统，UI 尺寸按屏幕自适应
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.0)),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

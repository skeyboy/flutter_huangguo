import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'src/providers/theme_provider.dart';
import 'src/router/app_router.dart';
import 'src/theme/app_theme.dart';

class HuangguoDesktopApp extends ConsumerWidget {
  const HuangguoDesktopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final routerConfig = ref.watch(desktopRouterConfigProvider);

    return TranslationProvider(
      child: MaterialApp.router(
        title: t.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: switch (themeMode) {
          ThemeModeChoice.system => ThemeMode.system,
          ThemeModeChoice.light => ThemeMode.light,
          ThemeModeChoice.dark => ThemeMode.dark,
        },
        locale: LocaleSettings.currentLocale.flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: routerConfig,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.0)),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

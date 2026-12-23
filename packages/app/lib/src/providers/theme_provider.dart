import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_provider.g.dart';

enum ThemeModeChoice { system, light, dark }

/// 主题模式状态（riverpod codegen）
@riverpod
class ThemeModeNotifier extends _$ThemeModeNotifier {
  @override
  ThemeModeChoice build() {
    return switch (GetIt.I<TokenStore>().themePref) {
      'light' => ThemeModeChoice.light,
      'dark' => ThemeModeChoice.dark,
      _ => ThemeModeChoice.system,
    };
  }

  void set(ThemeModeChoice choice) {
    state = choice;
    final value = switch (choice) {
      ThemeModeChoice.system => 'auto',
      ThemeModeChoice.light => 'light',
      ThemeModeChoice.dark => 'dark',
    };
    unawaited(GetIt.I<TokenStore>().setThemePref(value));
  }
}

/// 当前生效的 Brightness（供 UI 使用）
@riverpod
Brightness effectiveBrightness(Ref ref) {
  final choice = ref.watch(themeModeProvider);
  final platform = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  return switch (choice) {
    ThemeModeChoice.system => platform,
    ThemeModeChoice.light => Brightness.light,
    ThemeModeChoice.dark => Brightness.dark,
  };
}

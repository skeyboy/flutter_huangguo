import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_provider.g.dart';

enum ThemeModeChoice { system, light, dark }

/// 主题模式状态（riverpod codegen）
@riverpod
class ThemeModeNotifier extends _$ThemeModeNotifier {
  @override
  ThemeModeChoice build() => ThemeModeChoice.system;

  void set(ThemeModeChoice choice) => state = choice;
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

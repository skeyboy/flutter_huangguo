import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_provider.g.dart';

enum ThemeModeChoice { system, light, dark }

/// 桌面端主题模式（复用 core/TokenStore，与移动端保持同一偏好 Key）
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

/// 右侧详情区当前选中的内容（null 时不展示详情列）
sealed class BrowseSelection {
  const BrowseSelection();

  const factory BrowseSelection.video(String id) = VideoSelection;
  const factory BrowseSelection.topic(String slug) = TopicSelection;
}

final class VideoSelection extends BrowseSelection {
  const VideoSelection(this.id);
  final String id;
}

final class TopicSelection extends BrowseSelection {
  const TopicSelection(this.slug);
  final String slug;
}

/// 右侧详情区选中项（Riverpod 3 generator）
@riverpod
class BrowseSelectionNotifier extends _$BrowseSelectionNotifier {
  @override
  BrowseSelection? build() => null;

  void select(BrowseSelection? value) => state = value;

  void clear() => state = null;
}

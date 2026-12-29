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
///
/// 与移动端首页 / 详情页的次级页面一一对应：
/// - [VideoSelection] / [TopicSelection]：详情列
/// - [SectionMoreSelection]：分区「更多」分页列表（original / featured / latest / cate）
/// - [RankSelection]：三榜单（热播 / 推荐 / 潜力）
/// - [TagSelection]：标签筛选作品列表
/// - [AuthorSelection]：作者主页
sealed class BrowseSelection {
  const BrowseSelection();

  const factory BrowseSelection.video(String id) = VideoSelection;
  const factory BrowseSelection.topic(String slug) = TopicSelection;
  const factory BrowseSelection.sectionMore({
    required String type,
    required String id,
    String? title,
  }) = SectionMoreSelection;
  const factory BrowseSelection.rank() = RankSelection;
  const factory BrowseSelection.tag(String tag) = TagSelection;
  const factory BrowseSelection.author(String id) = AuthorSelection;
}

final class VideoSelection extends BrowseSelection {
  const VideoSelection(this.id);
  final String id;
}

final class TopicSelection extends BrowseSelection {
  const TopicSelection(this.slug);
  final String slug;
}

final class SectionMoreSelection extends BrowseSelection {
  const SectionMoreSelection({
    required this.type,
    required this.id,
    this.title,
  });
  final String type;
  final String id;
  final String? title;
}

final class RankSelection extends BrowseSelection {
  const RankSelection();
}

final class TagSelection extends BrowseSelection {
  const TagSelection(this.tag);
  final String tag;
}

final class AuthorSelection extends BrowseSelection {
  const AuthorSelection(this.id);
  final String id;
}

/// 右侧详情区选中项（Riverpod 3 generator）
///
/// 内部维护详情列导航栈，支持「详情 → 标签 / 作者 / 相关推荐 → 返回」：
/// - [select] 压入当前项并展示新页面
/// - [pop] 退回上一级，栈空时关闭详情列
/// - [clear] 清空栈并关闭详情列（切换 Sidebar Tab 时使用）
@Riverpod(keepAlive: true)
class BrowseSelectionNotifier extends _$BrowseSelectionNotifier {
  final List<BrowseSelection> _stack = [];

  @override
  BrowseSelection? build() => null;

  void select(BrowseSelection? value) {
    if (value == null) {
      clear();
      return;
    }
    if (value == state) return;
    final current = state;
    if (current != null) _stack.add(current);
    state = value;
  }

  void pop() {
    if (_stack.isEmpty) {
      state = null;
      return;
    }
    state = _stack.removeLast();
  }

  void clear() {
    _stack.clear();
    state = null;
  }
}

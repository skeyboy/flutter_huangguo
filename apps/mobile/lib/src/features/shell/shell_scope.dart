import 'package:flutter/widgets.dart';

/// 主壳向嵌套 Tab 页暴露的壳层能力（目前用于「刷短剧」退出全屏回到上一个 Tab）。
///
/// 由 [MainShellPage] 在 `AutoTabsRouter.builder` 中提供，Tab 页通过
/// [ShellTabsScope.maybeOf] 读取。
class ShellTabsScope extends InheritedWidget {
  const ShellTabsScope({
    super.key,
    required this.onExitSwipe,
    required this.swipeIndex,
    required super.child,
  });

  /// 退出「刷短剧」全屏：切回进入刷短剧之前的 Tab
  final VoidCallback onExitSwipe;

  /// 「刷短剧」Tab 在 Tab 列表中的索引
  final int swipeIndex;

  static ShellTabsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellTabsScope>();

  @override
  bool updateShouldNotify(ShellTabsScope oldWidget) =>
      onExitSwipe != oldWidget.onExitSwipe ||
      swipeIndex != oldWidget.swipeIndex;
}

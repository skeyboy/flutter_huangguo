import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../update/update_dialogs.dart';
import '../../router/app_router.dart';
import '../../utils/system_ui.dart';
import '../../widgets/hg_icons.dart';
import 'shell_scope.dart';

/// 应用主壳：底部 4 个 Tab（首页 / 发现 / 刷短剧 / 我的）。
///
/// Tab 切换由 auto_route 的 [AutoTabsRouter] 驱动，4 个 Tab 对应
/// [MainShellRoute] 下的嵌套子路由（HomeRoute / DiscoverRoute /
/// SwipeRoute / MineRoute），使用 IndexedStack 保持各 Tab 状态。
///
/// 「刷短剧」Tab 为全屏沉浸模式：隐藏底部 TabBar（并隐藏系统状态栏/导航栏），
/// 退出（系统返回键或页面内返回按钮）时返回进入刷短剧之前的那个 Tab。
@RoutePage()
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  static const int _swipeIndex = 2;

  static const List<PageRouteInfo> _tabs = [
    HomeRoute(),
    DiscoverRoute(),
    SwipeRoute(),
    MineRoute(),
  ];

  /// 进入「刷短剧」前所在的 Tab，退出全屏时回到这里
  int _lastNonSwipeIndex = 0;
  int _lastActiveIndex = 0;
  Orientation? _lastOrientation;

  @override
  void initState() {
    super.initState();
    AppSystemUi.setShellImmersive(false);
    unawaited(
      AppSystemUi.applyRotationPreference(
        GetIt.I<TokenStore>().followPhoneRotation,
      ),
    );
  }

  @override
  void dispose() {
    AppSystemUi.setShellImmersive(false);
    super.dispose();
  }

  void _exitSwipe(TabsRouter tabsRouter) {
    if (tabsRouter.activeIndex != _swipeIndex) return;
    tabsRouter.setActiveIndex(_lastNonSwipeIndex);
  }

  /// 根据 tabsRouter 当前索引同步沉浸态与「上一个非刷短剧 Tab」
  void _syncTabState(int activeIndex, Orientation orientation) {
    final activeChanged = activeIndex != _lastActiveIndex;
    final orientationChanged = orientation != _lastOrientation;
    if (!activeChanged && !orientationChanged) return;
    if (activeChanged) {
      _lastActiveIndex = activeIndex;
      if (activeIndex != _swipeIndex) {
        _lastNonSwipeIndex = activeIndex;
      }
    }
    _lastOrientation = orientation;
    unawaited(
      AppSystemUi.setShellImmersive(
        activeIndex == _swipeIndex,
        portrait: orientation == Orientation.portrait,
      ),
    );
  }

  BottomNavigationBarItem _navItem(
    ColorScheme scheme, {
    required String icon,
    required String label,
  }) {
    return BottomNavigationBarItem(
      icon: HgIcon(icon, size: 24, color: scheme.onSurfaceVariant),
      activeIcon: HgIcon(icon, size: 25, color: scheme.primary),
      label: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return UpdatePromptHost(
      child: AutoTabsRouter.builder(
        routes: _tabs,
        builder: (context, children, tabsRouter) {
          final activeIndex = tabsRouter.activeIndex;
          final safeIndex = activeIndex >= 0 && activeIndex < children.length
              ? activeIndex
              : 0;
          final onSwipe = safeIndex == _swipeIndex;
          _syncTabState(safeIndex, MediaQuery.orientationOf(context));
          final scheme = Theme.of(context).colorScheme;

          return PopScope(
            canPop: !onSwipe,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && onSwipe) _exitSwipe(tabsRouter);
            },
            child: ShellTabsScope(
              onExitSwipe: () => _exitSwipe(tabsRouter),
              swipeIndex: _swipeIndex,
              child: Scaffold(
                body: IndexedStack(index: safeIndex, children: children),
                bottomNavigationBar: onSwipe
                    ? null
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          border: Border(
                            top: BorderSide(
                              color: scheme.outlineVariant,
                              width: 0.6,
                            ),
                          ),
                        ),
                        child: BottomNavigationBar(
                          currentIndex: safeIndex,
                          onTap: (i) => tabsRouter.setActiveIndex(i),
                          type: BottomNavigationBarType.fixed,
                          elevation: 0,
                          backgroundColor: scheme.surface,
                          selectedItemColor: scheme.primary,
                          unselectedItemColor: scheme.onSurfaceVariant,
                          selectedIconTheme: const IconThemeData(size: 25),
                          unselectedIconTheme: const IconThemeData(size: 24),
                          items: [
                            _navItem(
                              scheme,
                              icon: HgIcons.home,
                              label: t.nav.home,
                            ),
                            _navItem(
                              scheme,
                              icon: HgIcons.discover,
                              label: t.nav.discover,
                            ),
                            _navItem(
                              scheme,
                              icon: HgIcons.swipe,
                              label: t.nav.swipe,
                            ),
                            _navItem(
                              scheme,
                              icon: HgIcons.mine,
                              label: t.nav.mine,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

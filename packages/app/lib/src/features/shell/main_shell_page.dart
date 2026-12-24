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
                    : BottomNavigationBar(
                        currentIndex: safeIndex,
                        onTap: (i) => tabsRouter.setActiveIndex(i),
                        type: BottomNavigationBarType.fixed,
                        elevation: 16,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        selectedItemColor: Theme.of(context)
                            .colorScheme
                            .primary,
                        unselectedItemColor: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                        selectedFontSize: 12,
                        unselectedFontSize: 11,
                        selectedIconTheme: const IconThemeData(size: 26),
                        unselectedIconTheme: const IconThemeData(size: 24),
                        items: [
                          BottomNavigationBarItem(
                            icon: const HgIcon(
                              HgIcons.home,
                              size: 24,
                              color: Colors.grey,
                            ),
                            activeIcon: HgIcon(
                              HgIcons.home,
                              size: 24,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: t.nav.home,
                          ),
                          BottomNavigationBarItem(
                            icon: const HgIcon(
                              HgIcons.discover,
                              size: 24,
                              color: Colors.grey,
                            ),
                            activeIcon: HgIcon(
                              HgIcons.discover,
                              size: 24,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: t.nav.discover,
                          ),
                          BottomNavigationBarItem(
                            icon: const HgIcon(
                              HgIcons.swipe,
                              size: 24,
                              color: Colors.grey,
                            ),
                            activeIcon: HgIcon(
                              HgIcons.swipe,
                              size: 24,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: t.nav.swipe,
                          ),
                          BottomNavigationBarItem(
                            icon: const HgIcon(
                              HgIcons.mine,
                              size: 24,
                              color: Colors.grey,
                            ),
                            activeIcon: HgIcon(
                              HgIcons.mine,
                              size: 24,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: t.nav.mine,
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

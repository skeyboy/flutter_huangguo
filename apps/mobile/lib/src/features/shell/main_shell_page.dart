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
import 'double_back_exit.dart';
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

  /// 主壳所在路由是否位于栈顶（无 PlayerRoute 等全屏路由压在上面）
  bool _lastShellCurrent = true;

  late final DoubleBackExitController _exitController;

  @override
  void initState() {
    super.initState();
    _exitController = DoubleBackExitController(
      store: GetIt.I<TokenStore>(),
    );
    AppSystemUi.setShellImmersive(false);
    unawaited(
      AppSystemUi.applyRotationPreference(
        GetIt.I<TokenStore>().followPhoneRotation,
      ),
    );
  }

  @override
  void dispose() {
    _exitController.dispose();
    AppSystemUi.setShellImmersive(false);
    super.dispose();
  }

  void _exitSwipe(TabsRouter tabsRouter) {
    if (tabsRouter.activeIndex != _swipeIndex) return;
    final target = _lastNonSwipeIndex == _swipeIndex ? 0 : _lastNonSwipeIndex;
    tabsRouter.setActiveIndex(target);
  }

  /// 根据 tabsRouter 当前索引同步沉浸态与「上一个非刷短剧 Tab」。
  ///
  /// 有全屏路由（播放器 / 详情）压在主壳之上时，系统 UI 由该路由自行管理，
  /// 主壳只记录 Tab 变化、不写系统 UI；等该路由返回、主壳重新成为栈顶时再
  /// 无条件重刷一次，避免沉浸态/状态栏停留在错误状态。
  void _syncTabState(
    int activeIndex,
    Orientation orientation, {
    required bool shellCurrent,
  }) {
    final activeChanged = activeIndex != _lastActiveIndex;
    final orientationChanged = orientation != _lastOrientation;
    final becameCurrent = shellCurrent && !_lastShellCurrent;
    _lastShellCurrent = shellCurrent;
    if (activeChanged) {
      _lastActiveIndex = activeIndex;
      if (activeIndex != _swipeIndex) {
        _lastNonSwipeIndex = activeIndex;
      }
    }
    if (!shellCurrent) return;
    _lastOrientation = orientation;
    if (!activeChanged && !orientationChanged && !becameCurrent) return;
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
          // 主壳被全屏路由覆盖时不能拦截返回：否则 auto_route 的系统返回分发
          // 会被壳层 PopScope(canPop:false) 误吞或提前触发 _exitSwipe，导致
          // 返回后落到错误 Tab / 连续返回直接退出。
          final shellCurrent = ModalRoute.isCurrentOf(context) ?? true;
          _syncTabState(
            safeIndex,
            MediaQuery.orientationOf(context),
            shellCurrent: shellCurrent,
          );
          final scheme = Theme.of(context).colorScheme;

          return ShellBackGate(
            onSwipe: onSwipe,
            onExitSwipe: () => _exitSwipe(tabsRouter),
            onHome: safeIndex == 0,
            onHomeBack: safeIndex == 0
                ? () => unawaited(_exitController.handleBack(context))
                : null,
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

/// 主壳返回闸：仅当主壳路由位于栈顶时拦截系统返回。
///
/// - 「刷短剧」Tab：转为 [onExitSwipe]（回到进入刷短剧前的 Tab）。
/// - 首页 Tab：交由 [onHomeBack]（短时间连按两次才退出，首次弹说明或 Toast）。
/// - 其他 Tab 或有 `PlayerRoute` / 详情等全屏路由压在主壳之上时：
///   [ModalRoute.isCurrentOf] 为 false 或无需拦截，闸口直接放行，避免与
///   `AutoTabsRouter` 的系统返回分发冲突。
class ShellBackGate extends StatelessWidget {
  const ShellBackGate({
    super.key,
    required this.onSwipe,
    required this.onExitSwipe,
    required this.child,
    this.onHome = false,
    this.onHomeBack,
  });

  final bool onSwipe;
  final VoidCallback onExitSwipe;
  final Widget child;
  final bool onHome;
  final VoidCallback? onHomeBack;

  @override
  Widget build(BuildContext context) {
    final shellCurrent = ModalRoute.isCurrentOf(context) ?? true;
    final interceptBack = shellCurrent &&
        (onSwipe || (onHome && onHomeBack != null));
    return PopScope(
      canPop: !interceptBack,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !interceptBack) return;
        if (onSwipe) {
          onExitSwipe();
        } else {
          onHomeBack?.call();
        }
      },
      child: child,
    );
  }
}

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hg_mobile/src/features/shell/main_shell_page.dart';
import 'package:hg_mobile/src/router/app_router.dart';

/// 复现主壳 AutoTabsRouter.builder + ShellBackGate + 顶层 PlayerRoute 的
/// 真实路由结构，覆盖「刷短剧 → 点击跳播放页 → 返回」的导航回归。
///
/// 使用轻量页面替身，避免真机/网络/媒体依赖，同时直接复用生产代码中的
/// [ShellBackGate] 与 [AppRouter.routeObserver]。

class _ShellRoute extends PageRouteInfo<void> {
  const _ShellRoute() : super('MainShellRoute');
  static PageInfo page = PageInfo(
    'MainShellRoute',
    builder: (_) => const _ShellPage(),
  );
}

class _HomeRoute extends PageRouteInfo<void> {
  const _HomeRoute() : super('HomeRoute');
  static PageInfo page = PageInfo(
    'HomeRoute',
    builder: (_) => const _TabPage('home'),
  );
}

class _DiscoverRoute extends PageRouteInfo<void> {
  const _DiscoverRoute() : super('DiscoverRoute');
  static PageInfo page = PageInfo(
    'DiscoverRoute',
    builder: (_) => const _TabPage('discover'),
  );
}

class _SwipeRoute extends PageRouteInfo<void> {
  const _SwipeRoute() : super('SwipeRoute');
  static PageInfo page = PageInfo(
    'SwipeRoute',
    builder: (_) => const _SwipePage(),
  );
}

class _MineRoute extends PageRouteInfo<void> {
  const _MineRoute() : super('MineRoute');
  static PageInfo page = PageInfo(
    'MineRoute',
    builder: (_) => const _TabPage('mine'),
  );
}

class _PlayerRoute extends PageRouteInfo<void> {
  const _PlayerRoute() : super('PlayerRoute');
  static final PageInfo page = PageInfo(
    'PlayerRoute',
    builder: (data) => _PlayerPage(
      onDispose: () {
        _playerDisposeOrder.add('player-dispose');
        _SwipePageState.events.add('player-dispose');
      },
    ),
  );
}

final List<String> _playerDisposeOrder = <String>[];

class _TabPage extends StatelessWidget {
  const _TabPage(this.label);
  final String label;

  @override
  Widget build(BuildContext context) =>
      Center(child: Text('tab-$label', textDirection: TextDirection.ltr));
}

class _PlayerPage extends StatefulWidget {
  const _PlayerPage({this.onDispose});
  final VoidCallback? onDispose;

  @override
  State<_PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<_PlayerPage> {
  @override
  void dispose() {
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: const Center(
          child: Text('player', textDirection: TextDirection.ltr),
        ),
      ),
    );
  }
}

class _SwipePage extends StatefulWidget {
  const _SwipePage();
  @override
  State<_SwipePage> createState() => _SwipePageState();
}

class _SwipePageState extends State<_SwipePage> with RouteAware {
  bool _active = false;
  bool _overlayActive = false;
  TabsRouter? _tabsRouter;
  ModalRoute<dynamic>? _subscribedRoute;
  int didPopNextCount = 0;
  int overlayFailures = 0;
  bool failOnce = false;

  static int openPlayerCount = 0;
  static final List<String> events = <String>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = AutoTabsRouter.of(context);
    if (!identical(tabs, _tabsRouter)) {
      _tabsRouter?.removeListener(_onTabsChanged);
      _tabsRouter = tabs;
      tabs.addListener(_onTabsChanged);
    }
    final route = ModalRoute.of(context);
    if (!identical(route, _subscribedRoute)) {
      if (_subscribedRoute != null) {
        AppRouter.routeObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      if (route != null) {
        AppRouter.routeObserver.subscribe(this, route);
      }
    }
    _syncActive();
  }

  @override
  void dispose() {
    if (_subscribedRoute != null) {
      AppRouter.routeObserver.unsubscribe(this);
      _subscribedRoute = null;
    }
    _tabsRouter?.removeListener(_onTabsChanged);
    super.dispose();
  }

  @override
  void didPopNext() {
    didPopNextCount++;
    events.add('didPopNext');
  }

  void _onTabsChanged() => _syncActive();

  void _syncActive() {
    _active = _tabsRouter?.activeIndex == 2;
  }

  /// 镜像生产代码 _openOverlayRoute：异常时 _overlayActive 仍必须复位。
  Future<void> _openOverlayRoute(Future<void> Function() body) async {
    if (!mounted || !_active || _overlayActive) return;
    _overlayActive = true;
    try {
      await body();
    } finally {
      _overlayActive = false;
    }
  }

  Future<void> _openPlayer() => _openOverlayRoute(() async {
        if (failOnce) {
          failOnce = false;
          overlayFailures++;
          events.add('open-failed');
          throw StateError('persist progress failed');
        }
        openPlayerCount++;
        events.add('push-player');
        if (!context.mounted) return;
        await context.router.push(const _PlayerRoute());
        events.add('pop-player');
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: GestureDetector(
          onTap: () {
            // 故意不 await，模拟生产代码 unawaited(_openPlayer(video))
            _openPlayer().catchError((Object _) {});
          },
          child: const Text(
            'swipe-open-player',
            textDirection: TextDirection.ltr,
          ),
        ),
      ),
    );
  }
}

class _ShellPage extends StatefulWidget {
  const _ShellPage();
  @override
  State<_ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<_ShellPage> {
  static const _swipeIndex = 2;
  static const _tabs = [
    _HomeRoute(),
    _DiscoverRoute(),
    _SwipeRoute(),
    _MineRoute(),
  ];
  int _lastNonSwipeIndex = 0;
  int exitSwipeCount = 0;
  static TabsRouter? lastTabsRouter;

  void _exitSwipe(TabsRouter tabsRouter) {
    if (tabsRouter.activeIndex != _swipeIndex) return;
    exitSwipeCount++;
    final target = _lastNonSwipeIndex == _swipeIndex ? 0 : _lastNonSwipeIndex;
    tabsRouter.setActiveIndex(target);
  }

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter.builder(
      routes: _tabs,
      builder: (context, children, tabsRouter) {
        lastTabsRouter = tabsRouter;
        final activeIndex = tabsRouter.activeIndex;
        final safeIndex =
            activeIndex >= 0 && activeIndex < children.length ? activeIndex : 0;
        final onSwipe = safeIndex == _swipeIndex;
        if (!onSwipe) _lastNonSwipeIndex = safeIndex;
        return ShellBackGate(
          onSwipe: onSwipe,
          onExitSwipe: () => _exitSwipe(tabsRouter),
          child: Scaffold(
            body: IndexedStack(index: safeIndex, children: children),
            bottomNavigationBar: onSwipe
                ? null
                : BottomNavigationBar(
                    currentIndex: safeIndex,
                    onTap: tabsRouter.setActiveIndex,
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.home),
                        label: 'home',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.search),
                        label: 'discover',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.play_arrow),
                        label: 'swipe',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.person),
                        label: 'mine',
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

RootStackRouter _createRouter() => RootStackRouter.build(
      routes: [
        AutoRoute(
          path: '/',
          page: _ShellRoute.page,
          initial: true,
          children: [
            AutoRoute(path: 'home', page: _HomeRoute.page, initial: true),
            AutoRoute(path: 'discover', page: _DiscoverRoute.page),
            AutoRoute(path: 'swipe', page: _SwipeRoute.page),
            AutoRoute(path: 'mine', page: _MineRoute.page),
          ],
        ),
        AutoRoute(path: '/play/:id/:ep', page: _PlayerRoute.page),
      ],
    );

void main() {
  setUp(() {
    _ShellPageState.lastTabsRouter = null;
    _SwipePageState.openPlayerCount = 0;
    _SwipePageState.events.clear();
    _playerDisposeOrder.clear();
  });

  testWidgets('刷短剧跳播放器后返回：仅弹出播放器，不误触发 _exitSwipe', (
    tester,
  ) async {
    final router = _createRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          navigatorObservers: () => [AppRouter.routeObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 从首页进入刷短剧 Tab（记录 _lastNonSwipeIndex = 0）
    await tester.tap(find.text('swipe'));
    await tester.pumpAndSettle();
    expect(_ShellPageState.lastTabsRouter!.activeIndex, 2);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.tap(find.text('swipe-open-player'));
    await tester.pumpAndSettle();
    expect(router.stack.map((p) => p.name), ['MainShellRoute', 'PlayerRoute']);
    expect(find.text('player'), findsOneWidget);

    // 系统返回：先弹出 PlayerRoute，主壳 ShellBackGate 因 isCurrent=false 放行
    expect(await router.delegate().popRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(router.stack.map((p) => p.name), ['MainShellRoute']);
    expect(_ShellPageState.lastTabsRouter!.activeIndex, 2);
    expect(find.text('swipe-open-player'), findsOneWidget);

    // 再按一次返回，主壳栈顶时才退出刷短剧回到 _lastNonSwipeIndex
    expect(await router.delegate().popRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(_ShellPageState.lastTabsRouter!.activeIndex, 0);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('连续 3 次进入播放器并返回始终留在刷短剧 Tab', (tester) async {
    final router = _createRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          navigatorObservers: () => [AppRouter.routeObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('swipe'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('swipe-open-player'));
      await tester.pumpAndSettle();
      expect(router.stack.map((p) => p.name), ['MainShellRoute', 'PlayerRoute']);
      expect(await router.delegate().popRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(router.stack.map((p) => p.name), ['MainShellRoute']);
      expect(_ShellPageState.lastTabsRouter!.activeIndex, 2);
    }
    expect(_SwipePageState.openPlayerCount, 3);
  });

  testWidgets('RouteObserver.didPopNext 早于 push future 与 PlayerPage.dispose', (
    tester,
  ) async {
    final router = _createRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          navigatorObservers: () => [AppRouter.routeObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('swipe'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('swipe-open-player'));
    await tester.pumpAndSettle();
    expect(await router.delegate().popRoute(), isTrue);
    await tester.pumpAndSettle();

    // didPopNext 在 pop 动画开始时触发，早于 push future 完成与 PlayerPage.dispose；
    // 这正是 SwipePage 需要在 push 返回后再设一次恢复守卫的原因。
    expect(_SwipePageState.events, [
      'push-player',
      'didPopNext',
      'pop-player',
      'player-dispose',
    ]);
    expect(_playerDisposeOrder, ['player-dispose']);
  });

  testWidgets('overlay 导航异常时 _overlayActive 复位，不吞掉后续点击', (
    tester,
  ) async {
    final router = _createRouter();
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          navigatorObservers: () => [AppRouter.routeObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('swipe'));
    await tester.pumpAndSettle();

    final swipeState = tester.state<_SwipePageState>(find.byType(_SwipePage));
    swipeState.failOnce = true;
    await tester.tap(find.text('swipe-open-player'));
    await tester.pumpAndSettle();
    expect(swipeState.overlayFailures, 1);
    expect(router.stack.map((p) => p.name), ['MainShellRoute']);

    // 复位后可以再次正常进入播放页
    await tester.tap(find.text('swipe-open-player'));
    await tester.pumpAndSettle();
    expect(router.stack.map((p) => p.name), ['MainShellRoute', 'PlayerRoute']);
  });
}

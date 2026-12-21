import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../utils/system_ui.dart';
import '../discover/discover_page.dart';
import '../drama/drama_page.dart';
import '../home/home_page.dart';
import '../mine/mine_page.dart';
import '../swipe/swipe_page.dart';

/// 应用主壳：底部 5 个 Tab（首页 / 发现 / 短剧 / 刷短剧 / 我的）。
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
  static const int _swipeIndex = 3;

  int _index = 0;

  /// 进入「刷短剧」前所在的 Tab，退出全屏时回到这里
  int _lastNonSwipeIndex = 0;

  @override
  void initState() {
    super.initState();
    AppSystemUi.setShellImmersive(false);
  }

  @override
  void dispose() {
    AppSystemUi.setShellImmersive(false);
    super.dispose();
  }

  void _onTap(int i) {
    if (i == _swipeIndex) {
      setState(() => _index = i);
      AppSystemUi.setShellImmersive(true);
    } else {
      _lastNonSwipeIndex = i;
      setState(() => _index = i);
      AppSystemUi.setShellImmersive(false);
    }
  }

  void _exitSwipe() {
    if (_index != _swipeIndex) return;
    setState(() => _index = _lastNonSwipeIndex);
    AppSystemUi.setShellImmersive(false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final onSwipe = _index == _swipeIndex;

    return PopScope(
      canPop: !onSwipe,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && onSwipe) _exitSwipe();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            const HomePage(),
            const DiscoverPage(),
            const DramaPage(),
            SwipePage(active: onSwipe, onExit: _exitSwipe),
            const MinePage(),
          ],
        ),
        bottomNavigationBar: onSwipe
            ? null
            : BottomNavigationBar(
                currentIndex: _index,
                onTap: _onTap,
                items: [
                  BottomNavigationBarItem(
                      icon: const Icon(Icons.home_outlined),
                      activeIcon: const Icon(Icons.home),
                      label: t.nav.home),
                  BottomNavigationBarItem(
                      icon: const Icon(Icons.explore_outlined),
                      activeIcon: const Icon(Icons.explore),
                      label: t.nav.discover),
                  BottomNavigationBarItem(
                      icon: const Icon(Icons.video_library_outlined),
                      activeIcon: const Icon(Icons.video_library),
                      label: t.nav.drama),
                  BottomNavigationBarItem(
                      icon: const Icon(Icons.swipe_outlined),
                      activeIcon: const Icon(Icons.swipe),
                      label: t.nav.swipe),
                  BottomNavigationBarItem(
                      icon: const Icon(Icons.person_outline),
                      activeIcon: const Icon(Icons.person),
                      label: t.nav.mine),
                ],
              ),
      ),
    );
  }
}

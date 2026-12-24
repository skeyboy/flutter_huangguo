import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../router/app_router.dart';

/// 我的内容：观看历史 / 点赞 / 收藏 / 关注，支持 Tab 点击与左右手势滑动切换。
/// 4 个子页面均为独立 auto_route 路由，匿名账号也可直接查看本地数据。
@RoutePage()
class MyListPage extends StatelessWidget {
  const MyListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter.pageView(
      routes: const [
        HistoryListRoute(),
        CollectListRoute(),
        LikeListRoute(),
        FollowListRoute(),
      ],
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, child, pageController) {
        final t = Translations.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(t.mine.myContent)),
          body: DefaultTabController(
            length: 4,
            child: _MyListTabsView(
              child: child,
              pageController: pageController,
              // Tab 顺序必须与 routes / router children 一致，保证点击与滑动都切到对应子路由
              tabs: [
                Tab(text: t.myList.history),
                Tab(text: t.myList.collect),
                Tab(text: t.myList.like),
                Tab(text: t.myList.follow),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 将 PageView 的滑动位置与 TabBar 选中项双向同步。
class _MyListTabsView extends StatefulWidget {
  const _MyListTabsView({
    required this.child,
    required this.pageController,
    required this.tabs,
  });

  final Widget child;
  final PageController pageController;
  final List<Widget> tabs;

  @override
  State<_MyListTabsView> createState() => _MyListTabsViewState();
}

class _MyListTabsViewState extends State<_MyListTabsView> {
  TabController? _tabController;
  PageController? _listeningController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabController = DefaultTabController.of(context);
    _attachPageController(widget.pageController);
  }

  @override
  void didUpdateWidget(covariant _MyListTabsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pageController, widget.pageController)) {
      _attachPageController(widget.pageController);
    }
  }

  void _attachPageController(PageController controller) {
    _listeningController?.removeListener(_onPageChanged);
    _listeningController = controller;
    controller.addListener(_onPageChanged);
    _onPageChanged();
  }

  void _onPageChanged() {
    final controller = _listeningController;
    final tab = _tabController;
    if (controller == null || tab == null || !controller.hasClients) return;
    final page = controller.page?.round();
    if (page == null || page < 0 || page >= widget.tabs.length) return;
    if (tab.index != page) {
      tab.index = page;
    }
  }

  @override
  void dispose() {
    _listeningController?.removeListener(_onPageChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: 14),
          tabs: widget.tabs,
          onTap: (index) => widget.pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}

import 'package:auto_route/auto_route.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 右侧工作区的顶部 Tab：由 [AutoTabsRouter.tabBar] 与 auto_route 子路由同步。
@RoutePage()
class BrowsePage extends StatelessWidget {
  const BrowsePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return AutoTabsRouter.tabBar(
      builder: (context, child, tabController) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TabBar(
                controller: tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                tabs: [
                  Tab(text: t.desktop.recommend),
                  Tab(text: t.desktop.latest),
                  Tab(text: t.desktop.hot),
                  Tab(text: t.desktop.topics),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(child: child),
        ],
      ),
    );
  }
}

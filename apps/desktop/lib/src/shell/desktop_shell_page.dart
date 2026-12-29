import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/theme_provider.dart';
import '../router/app_router.dart';
import '../widgets/hg_icons.dart';

/// 桌面主壳：左侧 Sidebar（一级 Tab）+ 右侧工作区（顶部 Tab 列表 + 详情列）。
///
/// 所有 Tab 切换与详情显示均由 auto_route 管理：
/// - 左侧 Sidebar 通过 [TabsRouter] 切换 [DesktopShellRoute] 的 4 个一级子路由；
/// - 列表列 [AutoTabsRouter.builder] 保持各主 Tab 独立路由栈；
/// - 详情列 [AutoRouter.declarative] 依据 [browseSelectionProvider]
///   渲染 [VideoDetailRoute] / [TopicDetailRoute]，与列表列并行存在。
///   它位于 TabsRouter 的 RouterScope 之外，确保使用根路由的子集合。
@RoutePage()
class DesktopShellPage extends ConsumerStatefulWidget {
  const DesktopShellPage({super.key});

  static const double _sidebarWidth = 208;

  @override
  ConsumerState<DesktopShellPage> createState() => _DesktopShellPageState();
}

class _DesktopShellPageState extends ConsumerState<DesktopShellPage> {
  TabsRouter? _tabsRouter;
  final _activeIndex = ValueNotifier<int>(0);

  @override
  void dispose() {
    _activeIndex.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    ref.read(browseSelectionProvider.notifier).clear();
    _tabsRouter?.setActiveIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selection = ref.watch(browseSelectionProvider);
    final themeMode = ref.watch(themeModeProvider);
    final labels = <String>[
      t.desktop.sidebarBrowse,
      t.desktop.search,
      t.desktop.library,
      t.desktop.settings,
    ];
    final icons = <String>[
      HgIcons.discover,
      HgIcons.search,
      HgIcons.drama,
      HgIcons.mine,
    ];

    return Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: _activeIndex,
        builder: (context, active, _) {
          final showDetail = selection != null && active != 3;
          final clearSelection = () =>
              ref.read(browseSelectionProvider.notifier).clear();

          final listColumn = _WorkspaceTabs(
            onReady: (router) {
              _tabsRouter = router;
              _activeIndex.value = router.activeIndex;
            },
            onNavigate: (router) => _activeIndex.value = router.activeIndex,
          );

          return Row(
            children: [
              SizedBox(
                width: DesktopShellPage._sidebarWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    border: Border(
                      right: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            HgIcon(HgIcons.logo, size: 30),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.appName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  Text(
                                    t.desktop.edition,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (var i = 0; i < labels.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          child: _SidebarItem(
                            label: labels[i],
                            icon: icons[i],
                            selected: active == i,
                            onTap: () => _switchTab(i),
                          ),
                        ),
                      const Spacer(),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: t.desktop.appearance,
                              onPressed: () {
                                final next = switch (themeMode) {
                                  ThemeModeChoice.system => ThemeModeChoice.light,
                                  ThemeModeChoice.light => ThemeModeChoice.dark,
                                  ThemeModeChoice.dark => ThemeModeChoice.system,
                                };
                                ref
                                    .read(themeModeProvider.notifier)
                                    .set(next);
                              },
                              icon: Icon(
                                switch (themeMode) {
                                  ThemeModeChoice.light => Icons.light_mode_outlined,
                                  ThemeModeChoice.dark => Icons.dark_mode_outlined,
                                  ThemeModeChoice.system => Icons.brightness_auto_outlined,
                                },
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                t.desktop.localAccountHint,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (!showDetail) return listColumn;
                    final detail = _DetailPane(
                      selection: selection,
                      onClear: clearSelection,
                    );
                    if (constraints.maxWidth < 1000) return detail;
                    return Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                            ),
                            child: listColumn,
                          ),
                        ),
                        Expanded(flex: 5, child: detail),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 列表列：由 [AutoTabsRouter.builder] 托管 4 个一级 Tab 的独立路由栈。
class _WorkspaceTabs extends StatelessWidget {
  const _WorkspaceTabs({
    required this.onReady,
    required this.onNavigate,
  });

  final void Function(TabsRouter router) onReady;
  final void Function(TabsRouter router) onNavigate;

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter.builder(
      routes: [
        BrowseRoute(),
        SearchRoute(),
        LibraryRoute(),
        SettingsRoute(),
      ],
      onRouterReady: onReady,
      onNavigate: onNavigate,
      builder: (context, children, tabsRouter) => IndexedStack(
        index: tabsRouter.activeIndex,
        children: children,
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              HgIcon(
                icon,
                size: 21,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailPane extends StatelessWidget {
  const _DetailPane({required this.selection, required this.onClear});

  final BrowseSelection selection;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return AutoRouter.declarative(
      routes: (_) => [
        switch (selection) {
          VideoSelection(:final id) => VideoDetailRoute(id: id),
          TopicSelection(:final slug) => TopicDetailRoute(slug: slug),
        },
      ],
      onPopRoute: (_, __) => onClear(),
    );
  }
}

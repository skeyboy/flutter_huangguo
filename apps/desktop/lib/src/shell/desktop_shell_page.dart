import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/desktop_commands.dart';
import '../providers/theme_provider.dart';
import '../router/app_router.dart';
import '../widgets/desktop_shortcuts.dart';
import '../widgets/hg_icons.dart';

/// 桌面主壳：左侧 Sidebar（一级 Tab）+ 右侧工作区（顶部 Tab 列表 + 详情列）。
///
/// 所有 Tab 切换与详情显示均由 auto_route 管理：
/// - 左侧 Sidebar 位于 [AutoTabsRouter.builder] 内，直接使用当次构建传入的
///   [TabsRouter]，避免缓存已 dispose 的 router 或在 build 阶段通知外部状态；
/// - 列表列由 [AutoTabsRouter.builder] 以 IndexedStack 保活 4 个一级路由栈；
/// - 详情列 [AutoRouter.declarative] 依据 [browseSelectionProvider]
///   渲染作品 / 专题 / 分区更多 / 榜单 / 标签 / 作者路由，与列表列并行存在，
///   并通过 selection 历史栈支持次级页面返回。
///   它位于 TabsRouter 的 RouterScope 之外，确保使用根路由的子集合。
@RoutePage()
class DesktopShellPage extends ConsumerStatefulWidget {
  const DesktopShellPage({super.key});

  static const double _sidebarWidth = 208;

  @override
  ConsumerState<DesktopShellPage> createState() => _DesktopShellPageState();
}

class _DesktopShellPageState extends ConsumerState<DesktopShellPage> {
  /// 文本输入框获焦时跳过单键全局快捷键，避免干扰搜索/评论输入。
  bool _isTextInputFocused() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    var editing = false;
    if (context.widget is EditableText) return true;
    context.visitAncestorElements((element) {
      if (element.widget is EditableText) {
        editing = true;
        return false;
      }
      return true;
    });
    return editing;
  }

  void _goSidebar(int index) {
    if (_isTextInputFocused()) return;
    ref.read(desktopShellTabCommandProvider.notifier).goTo(index);
  }

  void _focusSearch() {
    ref.read(desktopShellTabCommandProvider.notifier).goTo(1);
    // 等目标 Tab 真正切到搜索页后再请求聚焦，避免聚焦到 offstage 的输入框。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(desktopSearchFocusProvider.notifier).request();
    });
  }

  void _stepTopTab(int delta) {
    if (_isTextInputFocused()) return;
    ref.read(desktopShellTabCommandProvider.notifier).goTo(0);
    ref.read(desktopBrowseTabCommandProvider.notifier).step(delta);
  }

  void _showShortcuts() {
    if (_isTextInputFocused()) return;
    unawaited(showDesktopShortcutsDialog(context));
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
    final clearSelection = () =>
        ref.read(browseSelectionProvider.notifier).clear();
    final popSelection = () =>
        ref.read(browseSelectionProvider.notifier).pop();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _focusSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _focusSearch,
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            _goSidebar(3),
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            _goSidebar(3),
        const SingleActivator(LogicalKeyboardKey.digit1): () => _goSidebar(0),
        const SingleActivator(LogicalKeyboardKey.digit2): () => _goSidebar(1),
        const SingleActivator(LogicalKeyboardKey.digit3): () => _goSidebar(2),
        const SingleActivator(LogicalKeyboardKey.digit4): () => _goSidebar(3),
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
            _stepTopTab(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
            _stepTopTab(1),
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_isTextInputFocused()) clearSelection();
        },
        const SingleActivator(LogicalKeyboardKey.question): _showShortcuts,
        const SingleActivator(LogicalKeyboardKey.question, shift: true):
            _showShortcuts,
        const SingleActivator(LogicalKeyboardKey.slash, shift: true):
            _showShortcuts,
      },
      child: Focus(
        autofocus: true,
        includeSemantics: false,
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              // 窄窗口下详情占满右侧；宽窗口下「列表 + 详情」按 3:5 分栏
              if (selection != null && constraints.maxWidth < 1000) {
                return _DetailPane(
                  selection: selection,
                  onPop: popSelection,
                );
              }

              final showDetail = selection != null;
              final rightWidth =
                  constraints.maxWidth - DesktopShellPage._sidebarWidth;
              final listWidth = showDetail ? rightWidth * 3 / 8 : rightWidth;

              return Row(
                children: [
                  SizedBox(
                    width: DesktopShellPage._sidebarWidth + listWidth,
                    child: AutoTabsRouter.builder(
                      routes: [
                        BrowseRoute(),
                        SearchRoute(),
                        LibraryRoute(),
                        SettingsRoute(),
                      ],
                      builder: (context, children, tabsRouter) {
                        final active = tabsRouter.activeIndex;
                        return _ShellShortcutBridge(
                          onTabRequest: (index) {
                            clearSelection();
                            tabsRouter.setActiveIndex(index);
                          },
                          child: Row(
                            children: [
                              SizedBox(
                                width: DesktopShellPage._sidebarWidth,
                                child: _Sidebar(
                                  labels: labels,
                                  icons: icons,
                                  active: active,
                                  themeMode: themeMode,
                                  onTap: (index) {
                                    clearSelection();
                                    tabsRouter.setActiveIndex(index);
                                  },
                                  onCycleTheme: () {
                                    final next = switch (themeMode) {
                                      ThemeModeChoice.system =>
                                        ThemeModeChoice.light,
                                      ThemeModeChoice.light =>
                                        ThemeModeChoice.dark,
                                      ThemeModeChoice.dark =>
                                        ThemeModeChoice.system,
                                    };
                                    ref
                                        .read(themeModeProvider.notifier)
                                        .set(next);
                                  },
                                ),
                              ),
                              Expanded(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: showDetail && active != 3
                                        ? Border(
                                            right: BorderSide(
                                              color: scheme.outlineVariant,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: IndexedStack(
                                    index: active,
                                    children: children,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (showDetail)
                    Expanded(
                      child: _DetailPane(
                        selection: selection,
                        onPop: popSelection,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 监听一次性侧栏切换命令；只使用当次构建传入的 [tabsRouter]，不缓存 router。
class _ShellShortcutBridge extends ConsumerWidget {
  const _ShellShortcutBridge({required this.onTabRequest, required this.child});

  final void Function(int index) onTabRequest;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(desktopShellTabCommandProvider, (_, next) {
      if (next.index >= 0 && next.index < 4) onTabRequest(next.index);
    });
    return child;
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.labels,
    required this.icons,
    required this.active,
    required this.themeMode,
    required this.onTap,
    required this.onCycleTheme,
  });

  final List<String> labels;
  final List<String> icons;
  final int active;
  final ThemeModeChoice themeMode;
  final void Function(int index) onTap;
  final VoidCallback onCycleTheme;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: _SidebarItem(
                label: labels[i],
                icon: icons[i],
                selected: active == i,
                onTap: () => onTap(i),
              ),
            ),
          const Spacer(),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: t.desktop.appearance,
                  onPressed: onCycleTheme,
                  icon: Icon(switch (themeMode) {
                    ThemeModeChoice.light => Icons.light_mode_outlined,
                    ThemeModeChoice.dark => Icons.dark_mode_outlined,
                    ThemeModeChoice.system => Icons.brightness_auto_outlined,
                  }, size: 19),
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
  const _DetailPane({required this.selection, required this.onPop});

  final BrowseSelection selection;
  final VoidCallback onPop;

  @override
  Widget build(BuildContext context) {
    return AutoRouter.declarative(
      routes: (_) => [
        switch (selection) {
          VideoSelection(:final id) => VideoDetailRoute(id: id),
          TopicSelection(:final slug) => TopicDetailRoute(slug: slug),
          SectionMoreSelection(:final type, :final id, :final title) =>
            SectionMoreRoute(type: type, id: id, title: title),
          RankSelection() => const RankRoute(),
          TagSelection(:final tag) => TagVideosRoute(tag: tag),
          AuthorSelection(:final id) => AuthorRoute(id: id),
        },
      ],
      onPopRoute: (_, __) => onPop(),
    );
  }
}

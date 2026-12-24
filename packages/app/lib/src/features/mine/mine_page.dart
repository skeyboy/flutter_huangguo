import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';

import '../../providers/auth_provider.dart';
import '../../router/app_router.dart';
import 'lists/library_list_view.dart';

/// 我的：沉浸式个人资料头 + 吸顶 Tab + 本地互动内容列表。
@RoutePage()
class MinePage extends ConsumerStatefulWidget {
  const MinePage({super.key});

  @override
  ConsumerState<MinePage> createState() => _MinePageState();
}

class _MinePageState extends ConsumerState<MinePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    unawaited(ref.read(authProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _avatarColor(String raw) {
    if (raw.startsWith('#') && raw.length == 7) {
      final value = int.tryParse(raw.substring(1), radix: 16);
      if (value != null) return Color(0xFF000000 | value);
    }
    return const Color(0xFF8C8C8C);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final auth = ref.watch(authProvider).value;
    final loggedIn = auth?.loggedIn ?? false;
    final user = auth?.user ?? UserProfile.empty();
    final name = loggedIn
        ? (user.nickname.trim().isNotEmpty
              ? user.nickname
              : (user.username.isNotEmpty ? user.username : t.mine.clickLogin))
        : t.mine.guest;
    final sign = loggedIn
        ? (user.sign.trim().isNotEmpty ? user.sign : t.mine.welcome)
        : t.mine.guestHint;
    final letter = name.trim().isEmpty ? '?' : name.trim().substring(0, 1);

    final scheme = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;
    final tabs =
        <({String label, LibraryKind kind, LibraryStreamFactory factory})>[
          (
            label: t.myList.history,
            kind: LibraryKind.history,
            factory: (repo) => repo.watchHistory(),
          ),
          (
            label: t.myList.collect,
            kind: LibraryKind.collect,
            factory: (repo) => repo.watchCollects(),
          ),
          (
            label: t.myList.like,
            kind: LibraryKind.like,
            factory: (repo) => repo.watchLikes(),
          ),
          (
            label: t.myList.follow,
            kind: LibraryKind.follow,
            factory: (repo) => repo.watchFollows(),
          ),
        ];
    return Scaffold(
      // 沉浸式：内容从屏幕顶部（状态栏下方）开始绘制，头部渐变延伸至状态栏区域
      extendBodyBehindAppBar: true,
      body: Column(
        children: [
          Expanded(
            // NestedScrollView + TabBarView：头部与吸顶 Tab 共用外层滚动，
            // 四个列表页各自独立滚动并支持左右滑动切换。
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(
                  child: _ImmersiveHeader(
                    topPadding: topPadding,
                    title: t.nav.mine,
                    settingsTooltip: t.mine.settings,
                    onSettings: () => context.router.pushPath('/settings'),
                    child: _ProfileCard(
                      color: _avatarColor(user.avatarColor),
                      letter: letter,
                      name: name,
                      sign: sign,
                      action: loggedIn ? t.mine.edit : t.mine.login,
                      onTap: () => loggedIn
                          ? context.router.push(const ProfileEditRoute())
                          : context.router.push(const LoginRoute()),
                    ),
                  ),
                ),
                // 吸顶 Tab 栏：头部滚出后固定在顶部，列表继续在其下方滚动
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _PinnedTabBarDelegate(
                    height: kTextTabBarHeight + topPadding,
                    surface: scheme.surface,
                    divider: scheme.outlineVariant,
                    child: Padding(
                      padding: EdgeInsets.only(top: topPadding),
                      child: TabBar(
                        controller: _tabController,
                        labelColor: scheme.primary,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        labelPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        tabs: [for (final tab in tabs) Tab(text: tab.label)],
                      ),
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                controller: _tabController,
                children: [
                  for (final tab in tabs)
                    _LibraryTabView(
                      key: PageStorageKey<LibraryKind>(tab.kind),
                      kind: tab.kind,
                      streamFactory: tab.factory,
                    ),
                ],
              ),
            ),
          ),
          if (loggedIn)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(
                        color: scheme.error.withValues(alpha: 0.5),
                      ),
                    ),
                    onPressed: () => _confirmLogout(context, t),
                    icon: const Icon(Icons.logout),
                    label: Text(t.mine.logout),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, Translations t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.mine.logoutTitle),
        content: Text(t.mine.logoutContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.update.later),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.mine.logoutConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.mine.loggedOut)));
  }
}

/// 「我的」单个 Tab 页：独立滚动容器 + 下拉刷新 + 本地互动列表。
class _LibraryTabView extends StatelessWidget {
  const _LibraryTabView({
    required this.kind,
    required this.streamFactory,
    super.key,
  });

  final LibraryKind kind;
  final LibraryStreamFactory streamFactory;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: LibraryListView.syncLibraryNow,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [LibraryListSliver(kind: kind, streamFactory: streamFactory)],
      ),
    );
  }
}

/// 沉浸式头部：渐变背景延伸至状态栏，标题与设置按钮顺延安全区。
class _ImmersiveHeader extends StatelessWidget {
  const _ImmersiveHeader({
    required this.topPadding,
    required this.title,
    required this.settingsTooltip,
    required this.onSettings,
    required this.child,
  });

  final double topPadding;
  final String title;
  final String settingsTooltip;
  final VoidCallback onSettings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scheme.primaryContainer, scheme.surface],
          stops: const [0.0, 0.9],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, topPadding + 4, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: onSettings,
                  tooltip: settingsTooltip,
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// 固定高度的吸顶 Tab 栏；头部滚出后渐显不透明背景，避免遮挡列表内容。
class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  _PinnedTabBarDelegate({
    required this.height,
    required this.surface,
    required this.divider,
    required this.child,
  });

  final double height;
  final Color surface;
  final Color divider;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final pinned = (shrinkOffset / height).clamp(0.0, 1.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface.withValues(alpha: pinned),
        border: Border(bottom: BorderSide(color: divider, width: 0.6)),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) =>
      oldDelegate.height != height ||
      oldDelegate.surface != surface ||
      oldDelegate.divider != divider ||
      oldDelegate.child != child;
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.color,
    required this.letter,
    required this.name,
    required this.sign,
    required this.action,
    required this.onTap,
  });

  final Color color;
  final String letter;
  final String name;
  final String sign;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: color,
                child: Text(
                  letter,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      sign,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      ),
    );
  }
}

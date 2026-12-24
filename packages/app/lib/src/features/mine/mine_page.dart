import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';

import '../../providers/auth_provider.dart';
import '../../router/app_router.dart';
import 'lists/collect_list_page.dart';
import 'lists/follow_list_page.dart';
import 'lists/history_list_page.dart';
import 'lists/like_list_page.dart';

/// 我的：个人资料、本地统计与四类内容列表。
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

  void _showTab(String type) {
    final index = switch (type) {
      'history' => 0,
      'collect' => 1,
      'like' => 2,
      'follow' => 3,
      _ => 0,
    };
    _tabController.animateTo(index);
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

    return Scaffold(
      appBar: AppBar(
        title: Text(t.nav.mine),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.router.pushPath('/settings'),
            tooltip: t.mine.settings,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                _ProfileCard(
                  color: _avatarColor(user.avatarColor),
                  letter: letter,
                  name: name,
                  sign: sign,
                  action: loggedIn ? t.mine.edit : t.mine.login,
                  onTap: () => loggedIn
                      ? context.router.push(const ProfileEditRoute())
                      : context.router.push(const LoginRoute()),
                ),
                const SizedBox(height: 16),
                _StatsRow(
                  labels: (
                    like: t.mine.like,
                    collect: t.mine.collect,
                    follow: t.mine.follow,
                    history: t.mine.historyCount,
                  ),
                  onTap: _showTab,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TabBar(
            controller: _tabController,
            labelColor: scheme.primary,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: const EdgeInsets.symmetric(horizontal: 14),
            tabs: [
              Tab(text: t.myList.history),
              Tab(text: t.myList.collect),
              Tab(text: t.myList.like),
              Tab(text: t.myList.follow),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                HistoryListPage(),
                CollectListPage(),
                LikeListPage(),
                FollowListPage(),
              ],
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

/// 统计行：无论是否登录都展示本地匿名账号的互动与历史数量。
class _StatsRow extends StatefulWidget {
  const _StatsRow({required this.labels, required this.onTap});

  final ({String like, String collect, String follow, String history}) labels;
  final void Function(String type) onTap;

  @override
  State<_StatsRow> createState() => _StatsRowState();
}

class _StatsRowState extends State<_StatsRow> {
  late final LocalLibraryRepository _repo;
  late final List<StreamSubscription<List<LibraryItem>>> _subs;

  int _like = 0;
  int _collect = 0;
  int _follow = 0;
  int _history = 0;

  @override
  void initState() {
    super.initState();
    _repo = GetIt.I<LocalLibraryRepository>();
    _subs = [
      _repo.watchLikes().listen((items) {
        if (mounted) setState(() => _like = items.length);
      }),
      _repo.watchCollects().listen((items) {
        if (mounted) setState(() => _collect = items.length);
      }),
      _repo.watchFollows().listen((items) {
        if (mounted) setState(() => _follow = items.length);
      }),
      _repo.watchHistory().listen((items) {
        if (mounted) setState(() => _history = items.length);
      }),
    ];
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labels = widget.labels;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
        child: Row(
          children: [
            _stat(scheme, 'like', '$_like', labels.like),
            _divider(scheme),
            _stat(scheme, 'collect', '$_collect', labels.collect),
            _divider(scheme),
            _stat(scheme, 'follow', '$_follow', labels.follow),
            _divider(scheme),
            _stat(scheme, 'history', '$_history', labels.history),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) =>
      Container(width: 1, height: 28, color: scheme.outlineVariant);

  Widget _stat(ColorScheme scheme, String type, String value, String label) {
    return Expanded(
      child: InkWell(
        onTap: () => widget.onTap(type),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

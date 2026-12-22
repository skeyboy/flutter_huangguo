import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../shell/shell_scope.dart';
import '../../widgets/common.dart';

/// 我的（主壳嵌套 Tab 路由 `MineRoute`）。
///
/// 参照 Huangguo-Short-Drama-App/pages/mine：
/// 资料卡 + 四项统计 + 我的内容 + 其他配置（消息/主题/线路/设置/关于/退出）。
@RoutePage()
class MinePage extends ConsumerStatefulWidget {
  const MinePage({super.key});

  @override
  ConsumerState<MinePage> createState() => _MinePageState();
}

class _MinePageState extends ConsumerState<MinePage> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(authProvider.notifier).refresh());
  }

  bool _requireLogin() {
    if (ref.read(authProvider).isLoggedIn) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(Translations.of(context).mine.notLoggedIn)),
    );
    unawaited(context.router.pushPath('/login'));
    return false;
  }

  void _openProfile() {
    if (!_requireLogin()) return;
    unawaited(context.router.pushPath('/profile/edit'));
  }

  void _openList(String type) {
    if (!_requireLogin()) return;
    unawaited(context.router.pushPath('/mine/list/$type'));
  }

  void _openMessages() {
    if (!_requireLogin()) return;
    unawaited(context.router.pushPath('/messages'));
  }

  Future<void> _logout() async {
    final t = Translations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.mine.logout),
        content: Text(t.mine.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authProvider.notifier).logout();
  }

  Future<void> _pickTheme() async {
    final t = Translations.of(context);
    final current = ref.read(themeModeProvider);
    final picked = await showModalBottomSheet<ThemeModeChoice>(
      context: context,
      builder: (ctx) => SafeArea(
        child: RadioGroup<ThemeModeChoice>(
          groupValue: current,
          onChanged: (v) {
            if (v != null) Navigator.of(ctx).pop(v);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final choice in ThemeModeChoice.values)
                RadioListTile<ThemeModeChoice>(
                  value: choice,
                  title: Text(switch (choice) {
                    ThemeModeChoice.system => t.common.followSystem,
                    ThemeModeChoice.light => t.common.light,
                    ThemeModeChoice.dark => t.common.dark,
                  }),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) ref.read(themeModeProvider.notifier).set(picked);
  }

  Future<void> _pickLine() async {
    final t = Translations.of(context);
    final resolver = GetIt.I<EndpointResolver>();
    await resolver.forceReprobe();
    if (!mounted) return;
    final current = GetIt.I<HgRuntimeConfig>().baseUrl;
    final lines = <EndpointLatency>[
      ...resolver.latencies,
      for (final url in HgApiConfig.endpoints)
        if (!resolver.latencies.any((e) => e.url == url))
          EndpointLatency(url: url, ms: 0, ok: true),
    ];
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    t.settings.switchLine,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    t.settings.lineHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            for (final line in lines)
              ListTile(
                title: Text(line.host),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (line.ms > 0) Text('${line.ms}ms'),
                    if (line.url == current)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.check, size: 18),
                      ),
                  ],
                ),
                onTap: () => Navigator.of(ctx).pop(line.url),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    await resolver.switchTo(picked);
    GetIt.I<EdgeClient>().clearSessions();
    if (mounted) setState(() {});
  }

  void _openAbout() {
    final t = Translations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.settings.about),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.settings.aboutText),
            const SizedBox(height: 12),
            Text(
              '${t.settings.currentLine}: '
              '${Uri.parse(GetIt.I<HgRuntimeConfig>().baseUrl).host}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openFeed() {
    final scope = ShellTabsScope.maybeOf(context);
    final tabs = AutoTabsRouter.of(context);
    if (scope != null) {
      tabs.setActiveIndex(scope.swipeIndex);
    } else {
      unawaited(context.router.pushPath('/swipe'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final auth = ref.watch(authProvider);
    final scheme = Theme.of(context).colorScheme;
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.nav.mine),
        actions: [
          IconButton(
            tooltip: t.mine.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => unawaited(context.router.pushPath('/settings')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // 资料卡
          Material(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _openProfile,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _avatar(user?.avatar, user?.displayName ?? '', scheme),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? t.mine.guest,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.sign?.isNotEmpty == true
                                ? user!.sign!
                                : t.mine.loginHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      auth.isLoggedIn ? t.mine.editProfile : t.mine.login,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (auth.isLoggedIn && user != null) _stats(t, user, scheme),

          _group(t.mine.myContent),
          _menuCard([
            _menu(Icons.history, t.mine.history, () => _openList('history')),
            _menu(
              Icons.favorite_border,
              t.mine.favorites,
              () => _openList('collect'),
            ),
            _menu(
              Icons.thumb_up_off_alt_outlined,
              t.mine.likes,
              () => _openList('like'),
            ),
            _menu(
              Icons.person_add_alt_1_outlined,
              t.mine.follows,
              () => _openList('follow'),
            ),
          ]),

          _group(t.mine.other),
          _menuCard([
            _menu(
              Icons.mail_outline,
              t.mine.messages,
              _openMessages,
              badge: auth.unread,
            ),
            _menu(Icons.play_arrow_rounded, t.mine.recommendFeed, _openFeed),
            _menu(
              Icons.router_outlined,
              t.mine.line,
              _pickLine,
              subtitle: Uri.parse(GetIt.I<HgRuntimeConfig>().baseUrl).host,
            ),
            _menu(
              Icons.palette_outlined,
              t.mine.theme,
              _pickTheme,
              subtitle: switch (ref.read(themeModeProvider)) {
                ThemeModeChoice.system => t.common.followSystem,
                ThemeModeChoice.light => t.common.light,
                ThemeModeChoice.dark => t.common.dark,
              },
            ),
            _menu(
              Icons.settings_outlined,
              t.mine.settings,
              () => unawaited(context.router.pushPath('/settings')),
            ),
            _menu(Icons.info_outline, t.mine.about, _openAbout),
          ]),

          if (auth.isLoggedIn) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: auth.busy ? null : _logout,
              icon: const Icon(Icons.logout),
              label: Text(t.mine.logout),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                minimumSize: const Size.fromHeight(46),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _avatar(String? url, String name, ColorScheme scheme) {
    final raw = (url ?? '').trim();
    if (raw.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: 56,
          height: 56,
          child: CoverImage(
            url: GetIt.I<HgRuntimeConfig>().resolveCover(raw),
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: 28,
      backgroundColor: scheme.primaryContainer,
      child: Text(
        name.isEmpty ? '?' : name.substring(0, 1),
        style: TextStyle(fontSize: 22, color: scheme.onPrimaryContainer),
      ),
    );
  }

  Widget _stats(Translations t, UserProfile user, ColorScheme scheme) {
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            _stat(t.account.like, user.likeCount, () => _openList('like')),
            _divider(scheme),
            _stat(
              t.account.collect,
              user.collectCount,
              () => _openList('collect'),
            ),
            _divider(scheme),
            _stat(
              t.account.follow,
              user.followingCount,
              () => _openList('follow'),
            ),
            _divider(scheme),
            _stat(
              t.account.history,
              user.historyCount,
              () => _openList('history'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) =>
      Container(width: 1, height: 28, color: scheme.outlineVariant);

  Widget _stat(
    String label,
    int value,
    VoidCallback onTap, {
    ColorScheme? scheme,
  }) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color:
                  scheme?.onSurfaceVariant ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _group(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _menuCard(List<Widget> children) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );

  Widget _menu(
    IconData icon,
    String label,
    VoidCallback onTap, {
    int badge = 0,
    String? subtitle,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, size: 21),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$badge',
                style: TextStyle(fontSize: 11, color: scheme.onPrimary),
              ),
            ),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
      onTap: onTap,
    );
  }
}

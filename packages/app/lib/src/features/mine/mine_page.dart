import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../update/update_dialogs.dart';
import '../update/update_models.dart';
import '../update/update_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../utils/system_ui.dart';

/// 我的（主壳嵌套 Tab 路由 `MineRoute`）
@RoutePage()
class MinePage extends ConsumerStatefulWidget {
  const MinePage({super.key});

  @override
  ConsumerState<MinePage> createState() => _MinePageState();
}

class _MinePageState extends ConsumerState<MinePage> {
  late final TokenStore _store;
  late final UpdateService _updateService;
  late bool _followPhoneRotation;
  late bool _autoPlayNext;

  @override
  void initState() {
    super.initState();
    _store = GetIt.I<TokenStore>();
    _updateService = GetIt.I<UpdateService>();
    _followPhoneRotation = _store.followPhoneRotation;
    _autoPlayNext = _store.autoPlayNext;
    unawaited(ref.read(authProvider.notifier).refresh());
    unawaited(GetIt.I<EndpointResolver>()
        .ensureReady()
        .then((_) {
          if (mounted) setState(() {});
        })
        .catchError((_) {}));
  }

  Color _avatarColor(String raw) {
    if (raw.startsWith('#') && raw.length == 7) {
      final value = int.tryParse(raw.substring(1), radix: 16);
      if (value != null) return Color(0xFF000000 | value);
    }
    return const Color(0xFF8C8C8C);
  }

  Color _latencyColor(int ms) {
    if (ms <= 300) return Colors.green;
    if (ms <= 800) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final auth = ref.watch(authProvider).value;
    final themeChoice = ref.watch(themeModeProvider);
    final loggedIn = auth?.loggedIn ?? false;
    final user = auth?.user ?? UserProfile.empty();
    final name = user.nickname.trim().isNotEmpty
        ? user.nickname
        : (user.username.isNotEmpty ? user.username : t.mine.clickLogin);
    final sign = loggedIn
        ? (user.sign.trim().isNotEmpty ? user.sign : t.mine.welcome)
        : t.mine.loginHint;
    final letter = name.trim().isEmpty ? '?' : name.trim().substring(0, 1);

    final scheme = Theme.of(context).colorScheme;
    final endpoints = GetIt.I<EndpointResolver>();
    final base = GetIt.I<HgRuntimeConfig>().baseUrl;
    final host = Uri.tryParse(base)?.host ?? base;
    final current = endpoints.latencies
        .where((e) => e.url == base && e.ok)
        .toList();
    final ms = current.isNotEmpty ? current.first.ms : null;

    return Scaffold(
      appBar: AppBar(title: Text(t.nav.mine)),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
          if (loggedIn) ...[
            _StatsRow(
              like: user.likeCount,
              collect: user.collectCount,
              follow: user.followingCount,
              history: user.historyCount,
              labels: (
                like: t.mine.like,
                collect: t.mine.collect,
                follow: t.mine.follow,
                history: t.mine.historyCount,
              ),
              onTap: (type) => context.router.push(MyListRoute(type: type)),
            ),
            const SizedBox(height: 20),
          ],
          _groupLabel(t.mine.myContent),
          _MenuCard(
            items: [
              _MenuItem(
                icon: Icons.history,
                title: t.mine.history,
                onTap: () => _goList(context, 'history', loggedIn),
              ),
              _MenuItem(
                icon: Icons.bookmark_border,
                title: t.mine.favorites,
                onTap: () => _goList(context, 'collect', loggedIn),
              ),
              _MenuItem(
                icon: Icons.thumb_up_off_alt_outlined,
                title: t.mine.likes,
                onTap: () => _goList(context, 'like', loggedIn),
              ),
              _MenuItem(
                icon: Icons.people_outline,
                title: t.mine.follow,
                onTap: () => _goList(context, 'follow', loggedIn),
              ),
            ],
          ),
          _groupLabel(t.mine.other),
          _MenuCard(
            items: [
              _MenuItem(
                icon: Icons.notifications_none,
                title: t.mine.messages,
                trailing: (auth?.unread ?? 0) > 0
                    ? _Badge(count: auth!.unread)
                    : null,
                onTap: () {
                  if (!_requireLogin(context, loggedIn)) return;
                  context.router.push(const MessagesRoute());
                },
              ),
              _MenuItem(
                icon: Icons.dynamic_feed_outlined,
                title: t.mine.feed,
                onTap: () => context.router.push(const FeedRoute()),
              ),
              _MenuItem(
                icon: Icons.public_outlined,
                title: t.mine.switchLine,
                subtitle: ms == null
                    ? host
                    : '$host · ${ms}${t.settings.latencyUnit}'
                        ' ${_latencyLabel(t, ms)}',
                subtitleColor: ms == null ? null : _latencyColor(ms),
                onTap: () => _showLineSheet(context),
              ),
              _MenuItem(
                icon: Icons.palette_outlined,
                title: t.mine.theme,
                subtitle: switch (themeChoice) {
                  ThemeModeChoice.system => t.common.followSystem,
                  ThemeModeChoice.light => t.common.light,
                  ThemeModeChoice.dark => t.common.dark,
                },
                onTap: () => _showThemeDialog(themeChoice),
              ),
              _MenuItem(
                icon: Icons.screen_rotation_outlined,
                title: t.mine.followPhoneRotation,
                trailing: Switch.adaptive(
                  value: _followPhoneRotation,
                  onChanged: _setFollowPhoneRotation,
                ),
                onTap: () =>
                    _setFollowPhoneRotation(!_followPhoneRotation),
              ),
              _MenuItem(
                icon: Icons.play_circle_outlined,
                title: t.player.autoPlayNext,
                trailing: Switch.adaptive(
                  value: _autoPlayNext,
                  onChanged: _setAutoPlayNext,
                ),
                onTap: () => _setAutoPlayNext(!_autoPlayNext),
              ),
              _MenuItem(
                icon: Icons.system_update_outlined,
                title: t.mine.checkUpdate,
                trailing: ValueListenableBuilder<UpdateState>(
                  valueListenable: _updateService.state,
                  builder: (_, st, __) {
                    final busy = st.status == UpdateStatus.checking;
                    final downloading = st.status == UpdateStatus.downloading;
                    final dot = st.isNewer || st.hasCachedApk;
                    final label = busy
                        ? t.update.checking
                        : downloading
                            ? '${st.progress}%'
                            : _updateService.currentVersionLabel;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (dot)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(label,
                            style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant)),
                      ],
                    );
                  },
                ),
                onTap: _checkUpdate,
              ),
              _MenuItem(
                icon: Icons.wifi_outlined,
                title: t.update.wifiOnly,
                trailing: ValueListenableBuilder<UpdateState>(
                  valueListenable: _updateService.state,
                  builder: (_, st, __) => Switch.adaptive(
                    value: st.wifiOnly,
                    onChanged: (v) => unawaited(_updateService.setWifiOnly(v)),
                  ),
                ),
                onTap: () => unawaited(
                  _updateService.setWifiOnly(!_updateService.state.value.wifiOnly),
                ),
              ),
              _MenuItem(
                icon: Icons.info_outline,
                title: t.mine.about,
                onTap: () => context.router.push(const AboutRoute()),
              ),
            ],
          ),
          if (loggedIn) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                ),
                onPressed: () => _confirmLogout(context, t),
                icon: const Icon(Icons.logout),
                label: Text(t.mine.logout),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _setFollowPhoneRotation(bool value) {
    if (_followPhoneRotation == value) return;
    setState(() => _followPhoneRotation = value);
    unawaited(_store.setFollowPhoneRotation(value));
    unawaited(AppSystemUi.applyRotationPreference(value));
  }

  void _setAutoPlayNext(bool value) {
    if (_autoPlayNext == value) return;
    setState(() => _autoPlayNext = value);
    unawaited(_store.setAutoPlayNext(value));
  }

  String _latencyLabel(Translations t, int ms) {
    if (ms <= 300) return t.settings.lineGood;
    if (ms <= 800) return t.settings.lineMid;
    return t.settings.lineSlow;
  }

  Widget _groupLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  bool _requireLogin(BuildContext context, bool loggedIn) {
    if (loggedIn) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(Translations.of(context).mine.pleaseLogin)),
    );
    context.router.push(const LoginRoute());
    return false;
  }

  void _goList(BuildContext context, String type, bool loggedIn) {
    if (!_requireLogin(context, loggedIn)) return;
    context.router.push(MyListRoute(type: type));
  }

  void _showLineSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _LineSheet(),
    );
  }

  void _showThemeDialog(ThemeModeChoice current) {
    final t = Translations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.mine.theme),
        content: RadioGroup<ThemeModeChoice>(
          groupValue: current,
          onChanged: (v) {
            if (v == null) return;
            ref.read(themeModeProvider.notifier).set(v);
            Navigator.of(dialogContext).pop();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(t.mine.themeSelected)),
              );
            }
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.mine.loggedOut)),
    );
  }

  Future<void> _checkUpdate() async {
    final t = Translations.of(context);
    final current = _updateService.state.value;
    if (current.status == UpdateStatus.checking) return;
    if (current.status == UpdateStatus.downloading) {
      if (mounted) await showDownloadProgressDialog(context, _updateService);
      return;
    }
    if (current.status == UpdateStatus.downloaded && current.hasCachedApk) {
      if (mounted) await showInstallDialog(context, _updateService);
      return;
    }

    final release = await _updateService.checkManually();
    if (!mounted || !context.mounted) return;
    if (release == null) {
      final failed = _updateService.state.value.status == UpdateStatus.failed;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failed ? t.update.failed : t.update.latest)),
      );
      return;
    }
    await showNewVersionDialog(context, _updateService, manual: true);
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
                      color: Colors.white),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text(sign,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13, color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onTap,
                child: Text(action),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.like,
    required this.collect,
    required this.follow,
    required this.history,
    required this.labels,
    required this.onTap,
  });

  final int like;
  final int collect;
  final int follow;
  final int history;
  final ({String like, String collect, String follow, String history}) labels;
  final void Function(String type) onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
        child: Row(
          children: [
            _stat(scheme, 'like', '$like', labels.like),
            _divider(scheme),
            _stat(scheme, 'collect', '$collect', labels.collect),
            _divider(scheme),
            _stat(scheme, 'follow', '$follow', labels.follow),
            _divider(scheme),
            _stat(scheme, 'history', '$history', labels.history),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) => Container(
        width: 1,
        height: 28,
        color: scheme.outlineVariant,
      );

  Widget _stat(ColorScheme scheme, String type, String value, String label) {
    return Expanded(
      child: InkWell(
        onTap: () => onTap(type),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary)),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback onTap;
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.items});

  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            _MenuTile(item: items[i], last: i == items.length - 1),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.last});

  final _MenuItem item;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(item.icon, size: 18, color: scheme.primary),
      ),
      title: Text(
        item.title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      subtitle: item.subtitle == null
          ? null
          : Text(
              item.subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: item.subtitleColor ?? scheme.onSurfaceVariant,
              ),
            ),
      trailing: item.trailing ??
          Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
      onTap: item.onTap,
      dense: false,
      minTileHeight: last ? 56 : 52,
      shape: last
          ? null
          : Border(
              bottom: BorderSide(color: scheme.outlineVariant, width: 0.4),
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
            fontSize: 11, color: scheme.onPrimary, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _LineSheet extends StatefulWidget {
  const _LineSheet();

  @override
  State<_LineSheet> createState() => _LineSheetState();
}

class _LineSheetState extends State<_LineSheet> {
  late final EndpointResolver _endpoints;
  List<EndpointLatency> _lines = const [];
  bool _measuring = false;

  @override
  void initState() {
    super.initState();
    _endpoints = GetIt.I<EndpointResolver>();
    _lines = List<EndpointLatency>.from(_endpoints.latencies);
    if (_lines.isEmpty) unawaited(_measure());
  }

  Future<void> _measure() async {
    if (_measuring) return;
    setState(() => _measuring = true);
    try {
      await _endpoints.forceReprobe();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(Translations.of(context).mine.lineMeasureFailed)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _lines = List<EndpointLatency>.from(_endpoints.latencies);
          _measuring = false;
        });
      }
    }
  }

  Future<void> _pick(EndpointLatency item) async {
    final t = Translations.of(context);
    if (!item.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.mine.lineUnavailable)),
      );
      return;
    }
    if (item.url == GetIt.I<HgRuntimeConfig>().baseUrl) return;
    await _endpoints.switchTo(item.url);
    GetIt.I<EdgeClient>().clearSessions();
    if (!mounted) return;
    setState(() {
      _lines = List<EndpointLatency>.from(_endpoints.latencies);
    });
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('${t.mine.lineSwitched} ${item.host}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final base = GetIt.I<HgRuntimeConfig>().baseUrl;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.mine.switchLine,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(t.mine.lineSubtitle,
                            style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _measuring ? null : _measure,
                    child: Text(
                        _measuring ? t.mine.lineMeasuring : t.mine.remeasure),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _lines.isEmpty
                  ? Center(
                      child: Text(
                        _measuring ? t.mine.lineMeasuringWait : t.mine.lineNoData,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _lines.length,
                      separatorBuilder: (_, __) => Divider(
                          height: 1, color: scheme.outlineVariant),
                      itemBuilder: (context, i) {
                        final item = _lines[i];
                        final selected = item.url == base;
                        final color = !item.ok
                            ? scheme.error
                            : item.ms <= 300
                                ? Colors.green
                                : item.ms <= 800
                                    ? Colors.orange
                                    : Colors.red;
                        return ListTile(
                          selected: selected,
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(item.host,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              if (selected)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(t.mine.lineInUse,
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: scheme.onPrimary)),
                                ),
                            ],
                          ),
                          trailing: Text(
                            item.ok
                                ? '${item.ms}${t.settings.latencyUnit}'
                                : t.mine.lineTimeout,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: color),
                          ),
                          onTap: () => _pick(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

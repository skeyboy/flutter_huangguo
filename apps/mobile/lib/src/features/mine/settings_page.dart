import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../update/update_dialogs.dart';
import '../update/update_models.dart';
import '../update/update_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/library_sync.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../services/alice_service.dart';
import '../../utils/system_ui.dart';
import '../../widgets/cover_provider.dart';

/// 设置页（`/settings` -> `SettingsRoute`）
@RoutePage()
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TokenStore _store;
  late final UpdateService _updateService;
  late final LocalLibraryRepository _library;
  late bool _followPhoneRotation;
  late bool _autoPlayNext;
  late bool _backgroundPip;
  late bool _aliceEnabled;
  late bool _exitHintEnabled;
  late bool _endRecommendHint;
  late int _endRecommendLeadSeconds;
  bool _anonymous = true;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _store = GetIt.I<TokenStore>();
    _updateService = GetIt.I<UpdateService>();
    _library = GetIt.I<LocalLibraryRepository>();
    _followPhoneRotation = _store.followPhoneRotation;
    _autoPlayNext = _store.autoPlayNext;
    _backgroundPip = _store.backgroundPip;
    _aliceEnabled = AliceService.instance.enabled.value;
    _exitHintEnabled = !_store.exitHintSuppressed;
    _endRecommendHint = _store.endRecommendHint;
    _endRecommendLeadSeconds = _store.endRecommendLeadSeconds;
    unawaited(_refreshAccount());
  }

  Future<void> _refreshAccount() async {
    final anonymous = await _library.isAnonymous();
    if (mounted) setState(() => _anonymous = anonymous);
  }

  Color _latencyColor(int ms) {
    if (ms <= 300) return Colors.green;
    if (ms <= 800) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    ref.listen(authProvider, (_, __) => unawaited(_refreshAccount()));
    final auth = ref.watch(authProvider).value;
    final loggedIn = auth?.loggedIn ?? false;
    final themeChoice = ref.watch(themeModeProvider);
    final scheme = Theme.of(context).colorScheme;
    final endpoints = GetIt.I<EndpointResolver>();
    final base = GetIt.I<HgRuntimeConfig>().baseUrl;
    final host = Uri.tryParse(base)?.host ?? base;
    final current = endpoints.latencies
        .where((e) => e.url == base && e.ok)
        .toList();
    final ms = current.isNotEmpty ? current.first.ms : null;

    return Scaffold(
      appBar: AppBar(title: Text(t.settings.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _groupLabel(t.settings.account),
          _MenuCard(
            items: [
              _MenuItem(
                icon: Icons.account_circle_outlined,
                title: _anonymous ? t.settings.anonymous : t.settings.bound,
                subtitle: _anonymous ? t.mine.guestHint : null,
                trailing: Icon(
                  Icons.refresh_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => unawaited(_refreshAccount()),
              ),
              if (loggedIn)
                _MenuItem(
                  icon: Icons.sync_outlined,
                  title: t.settings.syncNow,
                  trailing: _syncing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        )
                      : null,
                  onTap: _syncNow,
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
                onTap: () => _setFollowPhoneRotation(!_followPhoneRotation),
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
                icon: Icons.exit_to_app_outlined,
                title: t.settings.exitHint,
                subtitle: t.settings.exitHintHint,
                trailing: Switch.adaptive(
                  value: _exitHintEnabled,
                  onChanged: _setExitHint,
                ),
                onTap: () => _setExitHint(!_exitHintEnabled),
              ),
              _MenuItem(
                icon: Icons.auto_awesome_outlined,
                title: t.settings.endRecommendHint,
                subtitle: t.settings.endRecommendHintHint,
                trailing: Switch.adaptive(
                  value: _endRecommendHint,
                  onChanged: _setEndRecommendHint,
                ),
                onTap: () => _setEndRecommendHint(!_endRecommendHint),
              ),
              _MenuItem(
                icon: Icons.schedule_outlined,
                title: t.settings.endRecommendLead,
                subtitle: '${_endRecommendLeadSeconds}${t.settings.secondsBeforeEnd}',
                onTap: _showLeadTimeDialog,
              ),
              _MenuItem(
                icon: Icons.picture_in_picture_alt_outlined,
                title: t.settings.backgroundPip,
                subtitle: t.settings.backgroundPipHint,
                trailing: Switch.adaptive(
                  value: _backgroundPip,
                  onChanged: _setBackgroundPip,
                ),
                onTap: () => _setBackgroundPip(!_backgroundPip),
              ),
              _MenuItem(
                icon: Icons.network_check_outlined,
                title: t.settings.aliceNetworkDebug,
                subtitle: t.settings.aliceNetworkDebugHint,
                trailing: Switch.adaptive(
                  value: _aliceEnabled,
                  onChanged: _setAliceEnabled,
                ),
                onTap: () => _setAliceEnabled(!_aliceEnabled),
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
                            decoration: BoxDecoration(
                              color: scheme.error,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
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
                  _updateService.setWifiOnly(
                    !_updateService.state.value.wifiOnly,
                  ),
                ),
              ),
              _MenuItem(
                icon: Icons.cleaning_services_outlined,
                title: t.settings.clearCache,
                onTap: _clearCache,
              ),
              _MenuItem(
                icon: Icons.info_outline,
                title: t.mine.about,
                onTap: () => context.router.push(const AboutRoute()),
              ),
            ],
          ),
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

  void _setExitHint(bool enabled) {
    if (_exitHintEnabled == enabled) return;
    setState(() => _exitHintEnabled = enabled);
    unawaited(_store.setExitHintSuppressed(!enabled));
  }

  void _setEndRecommendHint(bool value) {
    if (_endRecommendHint == value) return;
    setState(() => _endRecommendHint = value);
    unawaited(_store.setEndRecommendHint(value));
  }

  void _setBackgroundPip(bool value) {
    if (_backgroundPip == value) return;
    setState(() => _backgroundPip = value);
    unawaited(_store.setBackgroundPip(value));
  }

  void _setAliceEnabled(bool value) {
    if (_aliceEnabled == value) return;
    setState(() => _aliceEnabled = value);
    // 开启只启用请求抓取与 App 内悬浮气泡，不拉起系统「悬浮窗权限」授权页；
    // 已授权系统悬浮窗时由 syncSystemOverlay 自动挂载原生全局悬浮球。
    unawaited(AliceService.instance.setEnabled(value));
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
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(t.mine.themeSelected)));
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

  void _showLeadTimeDialog() {
    final t = Translations.of(context);
    const choices = [5, 10, 15, 20, 30];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.settings.chooseLeadTime),
        content: RadioGroup<int>(
          groupValue: _endRecommendLeadSeconds,
          onChanged: (value) {
            if (value == null) return;
            setState(() => _endRecommendLeadSeconds = value);
            unawaited(_store.setEndRecommendLeadSeconds(value));
            Navigator.of(dialogContext).pop();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final seconds in choices)
                RadioListTile<int>(
                  key: Key('end-recommend-lead-$seconds'),
                  value: seconds,
                  title: Text('$seconds${t.settings.secondsBeforeEnd}'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _clearCache() async {
    final t = Translations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t.settings.clearCache),
        content: Text(t.settings.clearCacheConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.update.later),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.settings.clearCache),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await GetIt.I<CacheService>().clearLocalCache();
    await HgCoverStore.clear();
    await VideoPosterCache.instance.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.settings.cleared)));
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await GetIt.I<LibrarySyncService>().syncNow();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Translations.of(context).settings.syncDone)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${Translations.of(context).common.error}: $e')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
      unawaited(_refreshAccount());
    }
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++)
              _MenuTile(item: items[i], last: i == items.length - 1),
          ],
        ),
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
      trailing:
          item.trailing ??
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
          fontSize: 11,
          color: scheme.onPrimary,
          fontWeight: FontWeight.bold,
        ),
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
            content: Text(Translations.of(context).mine.lineMeasureFailed),
          ),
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.mine.lineUnavailable)));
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
                        Text(
                          t.mine.switchLine,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.mine.lineSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _measuring ? null : _measure,
                    child: Text(
                      _measuring ? t.mine.lineMeasuring : t.mine.remeasure,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _lines.isEmpty
                  ? Center(
                      child: Text(
                        _measuring
                            ? t.mine.lineMeasuringWait
                            : t.mine.lineNoData,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _lines.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: scheme.outlineVariant),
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
                                child: Text(
                                  item.host,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (selected)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    t.mine.lineInUse,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: scheme.onPrimary,
                                    ),
                                  ),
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
                              color: color,
                            ),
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

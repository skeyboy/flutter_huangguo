import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/cover_provider.dart';
import '../../widgets/desktop_shortcuts.dart';
import '../../widgets/hg_icons.dart';

/// 桌面设置页稳定控件标识。
class DesktopSettingsKeys {
  DesktopSettingsKeys._();

  static const autoPlayNext = ValueKey<String>('desktop_settings.autoPlayNext');
  static const switchLine = ValueKey<String>('desktop_settings.switchLine');
  static const shortcuts = ValueKey<String>('desktop_settings.shortcuts');
  static const lineDialog = ValueKey<String>('desktop_settings.lineDialog');
  static const helpButton = ValueKey<String>('desktop_settings.helpButton');

  static ValueKey<String> lineTile(String url) =>
      ValueKey<String>('desktop_settings.lineTile.$url');
}

@RoutePage()
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late bool _autoPlayNext;

  @override
  void initState() {
    super.initState();
    _autoPlayNext = tryGet<TokenStore>()?.autoPlayNext ?? true;
  }

  Future<void> _clearCache(BuildContext context) async {
    await GetIt.I<CacheService>().clearLocalCache();
    await HgCoverStore.clear();
    if (!context.mounted) return;
    final t = Translations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.desktop.cleared)));
  }

  void _setAutoPlayNext(bool value) {
    if (_autoPlayNext == value) return;
    setState(() => _autoPlayNext = value);
    final store = tryGet<TokenStore>();
    if (store != null) unawaited(store.setAutoPlayNext(value));
  }

  Color _latencyColor(int ms) {
    if (ms <= 300) return Colors.green;
    if (ms <= 800) return Colors.orange;
    return Colors.red;
  }

  int? _currentLatency(EndpointResolver? endpoints, String base) {
    if (endpoints == null) return null;
    for (final e in endpoints.latencies) {
      if (e.url == base && e.ok) return e.ms;
    }
    return null;
  }

  void _showLineDialog() {
    final endpoints = tryGet<EndpointResolver>();
    if (endpoints == null) {
      final t = Translations.of(context);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('${t.desktop.switchLine}: EndpointResolver')),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => _LineDialog(endpoints: endpoints),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final locale = LocaleSettings.currentLocale;
    final endpoints = tryGet<EndpointResolver>();
    final base = runtimeConfigOrFallback().baseUrl;
    final host = Uri.tryParse(base)?.host ?? base;
    final ms = _currentLatency(endpoints, base);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
        children: [
          Row(
            children: [
              HgIcon(HgIcons.logo, size: 44),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.appName,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${t.desktop.edition} · 1.0.0',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          _Section(
            title: t.desktop.appearance,
            child: Column(
              children: [
                _SettingTile(
                  title: t.desktop.themeHint,
                  trailing: SegmentedButton<ThemeModeChoice>(
                    segments: [
                      ButtonSegment(
                        value: ThemeModeChoice.system,
                        label: Text(t.common.followSystem),
                        icon: const Icon(
                          Icons.brightness_auto_outlined,
                          size: 16,
                        ),
                      ),
                      ButtonSegment(
                        value: ThemeModeChoice.light,
                        label: Text(t.common.light),
                        icon: const Icon(Icons.light_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ThemeModeChoice.dark,
                        label: Text(t.common.dark),
                        icon: const Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (next) =>
                        ref.read(themeModeProvider.notifier).set(next.first),
                  ),
                ),
                _SettingTile(
                  title: t.desktop.language,
                  trailing: SegmentedButton<AppLocale>(
                    segments: [
                      ButtonSegment(
                        value: AppLocale.zh,
                        label: const Text('简体中文'),
                      ),
                      ButtonSegment(
                        value: AppLocale.en,
                        label: const Text('English'),
                      ),
                    ],
                    selected: {locale},
                    onSelectionChanged: (next) =>
                        unawaited(LocaleSettings.setLocale(next.first)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(
            title: t.desktop.about,
            child: Column(
              children: [
                ListTile(
                  key: DesktopSettingsKeys.autoPlayNext,
                  title: Text(t.desktop.autoNext),
                  leading: const Icon(Icons.play_circle_outlined),
                  trailing: Switch.adaptive(
                    value: _autoPlayNext,
                    onChanged: _setAutoPlayNext,
                  ),
                  onTap: () => _setAutoPlayNext(!_autoPlayNext),
                ),
                ListTile(
                  key: DesktopSettingsKeys.switchLine,
                  title: Text(t.desktop.switchLine),
                  subtitle: Text(
                    ms == null ? host : '$host · $ms${t.settings.latencyUnit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ms == null ? null : _latencyColor(ms),
                    ),
                  ),
                  leading: const Icon(Icons.public_outlined),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showLineDialog,
                ),
                ListTile(
                  title: Text(t.desktop.localAccount),
                  subtitle: Text(t.desktop.localAccountHint),
                  leading: const Icon(Icons.account_circle_outlined),
                ),
                ListTile(
                  title: Text(t.desktop.clearCache),
                  leading: const Icon(Icons.cleaning_services_outlined),
                  trailing: OutlinedButton(
                    onPressed: () => _clearCache(context),
                    child: Text(t.desktop.clear),
                  ),
                ),
                ListTile(
                  title: Text(t.desktop.aboutDesc),
                  subtitle: Text('${t.desktop.version} 1.0.0'),
                  leading: const Icon(Icons.info_outline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Section(
            title: t.desktop.shortcutsHint,
            key: DesktopSettingsKeys.shortcuts,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DesktopShortcutsTable(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: DesktopSettingsKeys.helpButton,
                      onPressed: () => showDesktopShortcutsDialog(context),
                      icon: const Icon(Icons.keyboard_rounded, size: 16),
                      label: Text(t.desktop.shortcutHelp),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineDialog extends StatefulWidget {
  const _LineDialog({required this.endpoints});

  final EndpointResolver endpoints;

  @override
  State<_LineDialog> createState() => _LineDialogState();
}

class _LineDialogState extends State<_LineDialog> {
  bool _measuring = false;

  @override
  void initState() {
    super.initState();
    if (widget.endpoints.latencies.isEmpty) unawaited(_measure());
  }

  Future<void> _measure() async {
    if (_measuring) return;
    setState(() => _measuring = true);
    try {
      await widget.endpoints.forceReprobe();
    } catch (_) {
      // 测速失败时保留已有线路列表
    } finally {
      if (mounted) setState(() => _measuring = false);
    }
  }

  Future<void> _pick(EndpointLatency item) async {
    final t = Translations.of(context);
    if (!item.ok) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(t.common.error)));
      return;
    }
    final config = tryGet<HgRuntimeConfig>();
    if (item.url == (config?.baseUrl ?? '')) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await widget.endpoints.switchTo(item.url);
    config?.baseUrl = item.url;
    tryGet<EdgeClient>()?.clearSessions();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(t.desktop.lineSwitchDone)));
  }

  Color _latencyColor(int ms) {
    if (ms <= 300) return Colors.green;
    if (ms <= 800) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final base = runtimeConfigOrFallback().baseUrl;
    final lines = widget.endpoints.latencies;

    return AlertDialog(
      key: DesktopSettingsKeys.lineDialog,
      title: Text(t.desktop.switchLine),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (lines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    _measuring ? t.common.loading : t.common.empty,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              for (final item in lines)
                ListTile(
                  key: DesktopSettingsKeys.lineTile(item.url),
                  dense: true,
                  selected: item.url == base,
                  title: Text(
                    item.host,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    item.ok
                        ? '${item.ms}${t.settings.latencyUnit}'
                        : t.common.error,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: item.ok ? _latencyColor(item.ms) : scheme.error,
                    ),
                  ),
                  onTap: () => _pick(item),
                ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _measuring ? null : _measure,
          child: Text(t.common.retry),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(desktopCloseLabel()),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ),
        Card(child: child),
      ],
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(child: trailing),
        ],
      ),
    );
  }
}

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';

import '../../providers/theme_provider.dart';

/// 设置：外观主题 / 语言 / 线路 / 缓存 / 关于（个人中心功能配置）
@RoutePage()
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  EndpointResolver get _resolver => GetIt.I<EndpointResolver>();

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final themeChoice = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t.settings.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _section(t.settings.theme),
          _themeTile(t, themeChoice, scheme),
          _section(t.settings.language),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(t.settings.language),
            trailing: Text(LocaleSettings.currentLocale.name.toUpperCase()),
            onTap: () => _pickLanguage(t),
          ),
          _section(t.settings.line),
          ListTile(
            leading: const Icon(Icons.router_outlined),
            title: Text(t.settings.currentLine),
            subtitle: Text(Uri.parse(GetIt.I<HgRuntimeConfig>().baseUrl).host),
            onTap: () => _pickLine(t),
          ),
          _section(t.common.settings),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: Text(t.settings.clearCache),
            onTap: () => _clearCache(t),
          ),
          _section(t.settings.about),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(t.settings.about),
            subtitle: Text(t.settings.aboutText),
            isThreeLine: true,
          ),
          ListTile(
            leading: const Icon(Icons.numbers),
            title: Text(t.settings.version),
            trailing: const Text('1.0.0'),
          ),
        ],
      ),
    );
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _themeTile(
    Translations t,
    ThemeModeChoice choice,
    ColorScheme scheme,
  ) {
    return RadioGroup<ThemeModeChoice>(
      groupValue: choice,
      onChanged: (v) {
        if (v != null) ref.read(themeModeProvider.notifier).set(v);
      },
      child: Column(
        children: [
          for (final value in ThemeModeChoice.values)
            RadioListTile<ThemeModeChoice>(
              value: value,
              title: Text(switch (value) {
                ThemeModeChoice.system => t.settings.system,
                ThemeModeChoice.light => t.common.light,
                ThemeModeChoice.dark => t.common.dark,
              }),
            ),
        ],
      ),
    );
  }

  Future<void> _pickLanguage(Translations t) async {
    final picked = await showDialog<AppLocale>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t.settings.language),
        children: [
          for (final locale in AppLocale.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(locale),
              child: Text(locale.name.toUpperCase()),
            ),
        ],
      ),
    );
    if (picked != null) await LocaleSettings.setLocale(picked);
  }

  Future<void> _pickLine(Translations t) async {
    await _resolver.forceReprobe();
    if (!mounted) return;
    final measured = _resolver.latencies;
    final lines = <EndpointLatency>[
      ...measured,
      for (final url in HgApiConfig.endpoints)
        if (!measured.any((e) => e.url == url))
          EndpointLatency(url: url, ms: 0, ok: true),
    ];
    final current = GetIt.I<HgRuntimeConfig>().baseUrl;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t.settings.switchLine),
        children: [
          for (final line in lines)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(line.url),
              child: Row(
                children: [
                  Expanded(child: Text(line.host)),
                  if (line.url == current)
                    Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary),
                  if (line.ms > 0)
                    Text('${line.ms}ms', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    await _resolver.switchTo(picked);
    GetIt.I<EdgeClient>().clearSessions();
    if (mounted) setState(() {});
  }

  Future<void> _clearCache(Translations t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.settings.clearCache),
        content: Text(t.settings.clearCacheConfirm),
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
    await GetIt.I<CacheService>().clearLocalCache();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.settings.cacheCleared)));
  }
}

import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/theme_provider.dart';
import '../../widgets/cover_provider.dart';
import '../../widgets/hg_icons.dart';

@RoutePage()
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _clearCache(BuildContext context) async {
    await GetIt.I<CacheService>().clearLocalCache();
    await HgCoverStore.clear();
    if (!context.mounted) return;
    final t = Translations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.desktop.cleared)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final locale = LocaleSettings.currentLocale;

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
                        icon: const Icon(Icons.brightness_auto_outlined, size: 16),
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
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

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

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/theme_provider.dart';

/// 我的（主壳嵌套 Tab 路由 `MineRoute`）
@RoutePage()
class MinePage extends ConsumerWidget {
  const MinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Translations.of(context);
    final themeChoice = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(t.nav.mine)),
      body: ListView(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(t.mine.guest),
            accountEmail: const Text(''),
            currentAccountPicture: const CircleAvatar(
              child: Icon(Icons.person),
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(t.mine.history),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: Text(t.mine.favorites),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.thumb_up_off_alt_outlined),
            title: Text(t.mine.likes),
            onTap: () {},
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(t.common.theme,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          RadioGroup<ThemeModeChoice>(
            groupValue: themeChoice,
            onChanged: (v) {
              if (v != null) {
                ref.read(themeModeProvider.notifier).set(v);
              }
            },
            child: Column(
              children: [
                for (final choice in ThemeModeChoice.values)
                  RadioListTile<ThemeModeChoice>(
                    title: Text(switch (choice) {
                      ThemeModeChoice.system => t.common.followSystem,
                      ThemeModeChoice.light => t.common.light,
                      ThemeModeChoice.dark => t.common.dark,
                    }),
                    value: choice,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../update/update_service.dart';
import '../../router/app_router.dart';

/// 关于与站点（参考项目 pages/more/more.uvue，简化版）
@RoutePage()
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(t.about.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t.about.brand,
            style: TextStyle(
                fontSize: 24, fontWeight: FontWeight.bold, color: scheme.primary),
          ),
          const SizedBox(height: 20),
          _section(t.about.entries),
          _entry(icon: Icons.topic_outlined, label: t.about.topics, onTap: () => context.router.push(const TopicRoute())),
          _entry(icon: Icons.article_outlined, label: t.about.posts, onTap: () => context.router.push(const PostsRoute())),
          _entry(icon: Icons.dynamic_feed_outlined, label: t.about.feed, onTap: () => context.router.push(const FeedRoute())),
          _entry(icon: Icons.leaderboard_outlined, label: t.about.rank, onTap: () => context.router.push(const RankRoute())),
          const SizedBox(height: 16),
          _section(t.about.disclaimerTitle),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(t.about.disclaimer,
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '${t.mine.version} ${GetIt.I<UpdateService>().currentVersionLabel}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _section(String label) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      );

  Widget _entry({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

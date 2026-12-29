import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

@RoutePage()
class BrowseTopicsPage extends ConsumerStatefulWidget {
  const BrowseTopicsPage({super.key});

  @override
  ConsumerState<BrowseTopicsPage> createState() => _BrowseTopicsPageState();
}

class _BrowseTopicsPageState extends ConsumerState<BrowseTopicsPage> {
  List<TopicItem> _topics = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final items = await repo.topics();
      if (mounted) setState(() => _topics = items);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = ref.watch(browseSelectionProvider);
    final config = runtimeConfigOrFallback();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Text(
              t.desktop.topics,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error, onRetry: _load)
                    : _topics.isEmpty
                        ? EmptyView(onRetry: _load)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                            itemCount: _topics.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 4),
                            itemBuilder: (context, index) {
                              final topic = _topics[index];
                              final isSelected = selected
                                  is TopicSelection &&
                                  selected.slug ==
                                      (topic.slug ?? topic.id);
                              return VideoTile(
                                title: topic.title,
                                coverUrl: config.resolveCover(topic.cover ?? ''),
                                subtitle: topic.intro,
                                badge: topic.videoCount != null
                                    ? '${topic.videoCount} ${t.desktop.topicWorks}'
                                    : null,
                                selected: isSelected,
                                onTap: () => ref
                                    .read(browseSelectionProvider.notifier)
                                    .select(
                                  TopicSelection(topic.slug ?? topic.id),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

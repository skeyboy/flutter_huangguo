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
class TopicDetailPage extends ConsumerStatefulWidget {
  const TopicDetailPage({required this.slug, super.key});

  final String slug;

  @override
  ConsumerState<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends ConsumerState<TopicDetailPage> {
  TopicDetail? _detail;
  bool _loading = true;
  String? _error;

  @override
  void didUpdateWidget(covariant TopicDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug) {
      _detail = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
      final detail = await repo.topicDetail(widget.slug, 1);
      if (mounted) setState(() => _detail = detail);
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
    final config = runtimeConfigOrFallback();

    if (_loading && _detail == null) return const LoadingView();
    if (_error != null && _detail == null) {
      return ErrorView(message: _error, onRetry: _load);
    }
    final detail = _detail;
    if (detail == null) return EmptyView(onRetry: _load);

    final topic = detail.topic;
    final videos = detail.videos ?? const <VideoCard>[];

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 54,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  IconButton(
                    tooltip: t.desktop.back,
                    onPressed: () =>
                        ref.read(browseSelectionProvider.notifier).clear(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      topic.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              children: [
                if (topic.cover != null && topic.cover!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 2.4,
                      child: CoverImage(url: config.resolveCover(topic.cover!)),
                    ),
                  ),
                if (topic.cover != null && topic.cover!.isNotEmpty)
                  const SizedBox(height: 16),
                Text(
                  topic.title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                if (topic.intro != null && topic.intro!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    topic.intro!,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Text(
                  t.desktop.topicWorks,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                if (videos.isEmpty)
                  EmptyView(onRetry: _load)
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final video in videos)
                        SizedBox(
                          width: 148,
                          child: _TopicVideoCard(
                            title: video.title,
                            cover: config.resolveCover(
                              video.cover ?? video.image ?? '',
                            ),
                            onTap: () => ref
                                .read(browseSelectionProvider.notifier)
                                .select(VideoSelection(video.id)),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicVideoCard extends StatelessWidget {
  const _TopicVideoCard({
    required this.title,
    required this.cover,
    required this.onTap,
  });

  final String title;
  final String cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
              child: AspectRatio(
                aspectRatio: 0.72,
                child: CoverImage(url: cover, memCacheWidth: 296),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

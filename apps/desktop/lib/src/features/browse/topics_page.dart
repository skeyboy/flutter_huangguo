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
                              return _TopicTile(
                                title: topic.title,
                                coverUrl: config.resolveCover(topic.cover ?? ''),
                                intro: topic.intro,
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

/// 专题列表项：左侧横版封面 + 右侧标题/简介/作品数。
///
/// 专题封面是横版（约 16:7），不能复用竖版 [VideoTile] 的 62×84 封面位，
/// 否则横版图进竖框会被压扁变形。
class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.title,
    required this.coverUrl,
    required this.intro,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String coverUrl;
  final String? intro;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final introText = intro?.trim() ?? '';
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.6)
          : Colors.transparent,
      borderRadius: selected ? null : BorderRadius.circular(10),
      shape: selected
          ? RoundedRectangleBorder(
              side: BorderSide(color: scheme.primary, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 256,
                  height: 112,
                  // 专题封面原图约 16:7：封面位按同比例放大，并用 BoxFit.contain
                  // 完整展示不裁切；仅限宽不限定高，解码按原图比例缩放避免压扁。
                  child: ColoredBox(
                    color: scheme.surfaceContainerHighest,
                    child: CoverImage(
                      url: coverUrl,
                      fit: BoxFit.contain,
                      memCacheWidth: 768,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.35,
                      ),
                    ),
                    if (introText.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        introText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

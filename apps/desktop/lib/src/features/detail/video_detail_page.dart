import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'comment_dialog.dart';
import 'interaction_bar.dart';

@RoutePage()
class VideoDetailPage extends ConsumerStatefulWidget {
  const VideoDetailPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<VideoDetailPage> createState() => _VideoDetailPageState();
}

class _VideoDetailPageState extends ConsumerState<VideoDetailPage> {
  VideoDetail? _detail;
  List<VideoCard> _related = [];
  bool _loading = true;
  String? _error;
  int? _resumeEp;
  int? _selectedEp;

  int? _readResumeEp() {
    try {
      return tryGet<CacheService>()?.progressOf(widget.id)?.ep;
    } catch (_) {
      return null;
    }
  }

  @override
  void didUpdateWidget(covariant VideoDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _detail = null;
      _related = [];
      _resumeEp = _readResumeEp();
      _selectedEp = _resumeEp;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void initState() {
    super.initState();
    _resumeEp = _readResumeEp();
    _selectedEp = _resumeEp;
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
      final detail = await repo.detail(widget.id);
      final related = await repo.related(widget.id, 1, size: 8);
      if (mounted) {
        setState(() {
          _detail = detail;
          _related = related.items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _back() => ref.read(browseSelectionProvider.notifier).pop();

  void _openTag(String tag) {
    final value = tag.trim();
    if (value.isEmpty) return;
    ref.read(browseSelectionProvider.notifier).select(TagSelection(value));
  }

  void _openAuthor(String uid) {
    if (uid.isEmpty) return;
    ref.read(browseSelectionProvider.notifier).select(AuthorSelection(uid));
  }

  void _openComments(int ep) =>
      showDesktopCommentDialog(context, videoId: widget.id, ep: ep);

  /// 当前选中集：优先用户选择（且未锁定），其次上次观看集，再回退第 1 集 /
  /// 第一集未锁定剧集（与移动端 `_resolveSelectedEp` 一致）。
  int _resolveSelectedEp(List<EpisodeItem> episodes) {
    final current = _selectedEp;
    if (current != null &&
        episodes.any((e) => e.epNum == current && !e.locked)) {
      return current;
    }
    if (episodes.isEmpty) return current ?? 1;
    final resume = _resumeEp;
    if (resume != null &&
        episodes.any((e) => e.epNum == resume && !e.locked)) {
      return resume;
    }
    for (final ep in episodes) {
      if (ep.epNum == 1 && !ep.locked) return ep.epNum;
    }
    for (final ep in episodes) {
      if (!ep.locked) return ep.epNum;
    }
    return episodes.first.epNum;
  }

  void _playEpisode(int ep) {
    final detail = _detail;
    if (detail == null) return;
    final episodes = detail.episodes ?? const <EpisodeItem>[];
    for (final item in episodes) {
      if (item.epNum == ep && item.locked) return;
    }
    setState(() => _selectedEp = ep);
    context.router.root.push(PlayerRoute(id: widget.id, ep: ep));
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

    final cover = config.resolveCover(detail.cover ?? '');
    final episodes = detail.episodes ?? const <EpisodeItem>[];
    final selectedEp = _resolveSelectedEp(episodes);
    final showResume =
        _resumeEp != null &&
        _resumeEp == selectedEp &&
        _selectedEp == _resumeEp;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(
            title: t.desktop.episodes,
            onBack: _back,
            trailing: FilledButton.icon(
              onPressed: () => _playEpisode(selectedEp),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: Text(t.desktop.playNow),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 156,
                        height: 214,
                        child: CoverImage(url: cover),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            detail.title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (detail.score != null && detail.score! > 0)
                                _MetaChip(
                                  icon: Icons.star_rounded,
                                  label: detail.score!.toStringAsFixed(1),
                                  color: AppColors.amber,
                                ),
                              if (detail.hot != null)
                                _MetaChip(
                                  icon: Icons.local_fire_department_outlined,
                                  label: formatCompactCount(
                                    context,
                                    detail.hot!,
                                  ),
                                ),
                              if (detail.episodeCount != null)
                                _MetaChip(
                                  icon: Icons.video_library_outlined,
                                  label:
                                      '${detail.episodeCount} ${t.desktop.episodes}',
                                ),
                              _MetaChip(
                                icon: Icons.check_circle_outline,
                                label: (detail.isFinished ?? false)
                                    ? t.desktop.finished
                                    : t.desktop.ongoing,
                              ),
                            ],
                          ),
                          if (detail.authorId != null &&
                              detail.authorId! > 0) ...[
                            const SizedBox(height: 10),
                            InkWell(
                              key: DesktopDetailKeys.author,
                              borderRadius: BorderRadius.circular(8),
                              onTap: () =>
                                  _openAuthor('${detail.authorId}'),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.person_outline,
                                      size: 16,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${t.desktop.author}：${(detail.authorName ?? '').trim().isEmpty ? '${detail.authorId}' : detail.authorName!.trim()}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 16,
                                      color: scheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ] else if (detail.authorName != null &&
                              detail.authorName!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              '${t.desktop.author}：${detail.authorName}',
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          DesktopInteractionBar(
                            detail: detail,
                            ep: selectedEp,
                            onCommentTap: () => _openComments(selectedEp),
                          ),
                          if (detail.tags != null && detail.tags!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                for (final tag in detail.tags!.take(8))
                                  if (tag.trim().isNotEmpty)
                                    ActionChip(
                                      key: DesktopDetailKeys.tag(tag),
                                      label: Text(
                                        tag,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      onPressed: () => _openTag(tag),
                                    ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  t.desktop.intro,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  (detail.description == null ||
                          detail.description!.trim().isEmpty)
                      ? t.desktop.noDescription
                      : detail.description!,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (episodes.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        '${t.desktop.episodes} (${episodes.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (showResume) ...[
                        const SizedBox(width: 10),
                        InkWell(
                          key: DesktopDetailKeys.resumeBadge,
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _playEpisode(selectedEp),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${t.detail.continueWatching} · $selectedEp',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ep in episodes)
                        SizedBox(
                          width: 68,
                          child: _EpisodeChip(
                            label: '${ep.epNum}',
                            locked: ep.locked,
                            selected: ep.epNum == selectedEp,
                            playTooltip: t.desktop.play,
                            onTap: ep.locked
                                ? null
                                : () => _playEpisode(ep.epNum),
                          ),
                        ),
                    ],
                  ),
                ],
                if (_related.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  Text(
                    t.desktop.related,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final item in _related)
                        SizedBox(
                          width: 128,
                          child: _RelatedCard(
                            title: item.title,
                            cover: config.resolveCover(
                              item.cover ?? item.image ?? '',
                            ),
                            onTap: () => ref
                                .read(browseSelectionProvider.notifier)
                                .select(VideoSelection(item.id)),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color ?? scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: color ?? scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _EpisodeChip extends StatefulWidget {
  const _EpisodeChip({
    required this.label,
    required this.locked,
    required this.selected,
    required this.playTooltip,
    required this.onTap,
  });

  final String label;
  final bool locked;
  final bool selected;
  final String playTooltip;
  final VoidCallback? onTap;

  @override
  State<_EpisodeChip> createState() => _EpisodeChipState();
}

class _EpisodeChipState extends State<_EpisodeChip> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = widget.locked;
    final selected = widget.selected;
    final showPlayIcon = !locked && (selected || _hovering);

    Widget chip = Material(
      color: selected ? scheme.primary : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 38,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showPlayIcon) ...[
                  Icon(
                    Icons.play_arrow_rounded,
                    size: 14,
                    color: selected ? scheme.onPrimary : scheme.primary,
                  ),
                  const SizedBox(width: 2),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? scheme.onPrimary
                        : (locked
                            ? scheme.onSurfaceVariant.withValues(alpha: 0.45)
                            : scheme.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (locked) return chip;
    return Tooltip(
      message: widget.playTooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: chip,
      ),
    );
  }
}

class _RelatedCard extends StatelessWidget {
  const _RelatedCard({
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
                child: CoverImage(url: cover, memCacheWidth: 256),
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

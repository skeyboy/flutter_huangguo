import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/detail_providers.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';
import '../../widgets/video_card.dart';

/// 从播放页返回或初次进入时，解析可直接续播的集数（仅接受未锁定且可播的集）。
int? resolveDetailResumeEpisode(
  PlayProgress? progress,
  List<EpisodeItem> episodes,
  int? fallback,
) {
  final ep = progress?.ep;
  if (ep == null || ep < 1) return fallback;
  if (episodes.isEmpty) return ep;
  for (final item in episodes) {
    if (item.epNum == ep && !item.locked) return ep;
  }
  return fallback;
}

@RoutePage()
class DetailPage extends ConsumerStatefulWidget {
  const DetailPage({super.key, @PathParam('id') required this.id});

  final String id;

  @override
  ConsumerState<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends ConsumerState<DetailPage> {
  int? _selectedEp;

  @override
  void initState() {
    super.initState();
    // 默认选中上次观看的集数，配合播放器进度记录实现「继续播放」
    try {
      _selectedEp = GetIt.I<CacheService>().progressOf(widget.id)?.ep;
    } catch (_) {
      _selectedEp = null;
    }
  }

  PlayProgress? _cachedProgress() {
    try {
      return GetIt.I<CacheService>().progressOf(widget.id);
    } catch (_) {
      return null;
    }
  }

  /// 从播放页返回后用最新进度刷新选中集；仅当详情已加载且该集可播时生效。
  void _syncSelectedEpFromProgress() {
    if (!mounted) return;
    final progress = _cachedProgress();
    if (progress == null || (progress.ep <= 1 && progress.positionMs <= 0)) {
      return;
    }
    final detailAsync = ref.read(videoDetailProvider(widget.id));
    final episodes = detailAsync is AsyncData<VideoDetail>
        ? detailAsync.value.episodes ?? const <EpisodeItem>[]
        : const <EpisodeItem>[];
    final resumed = resolveDetailResumeEpisode(
      progress,
      episodes,
      _selectedEp,
    );
    if (resumed != null && resumed != _selectedEp && mounted) {
      setState(() => _selectedEp = resumed);
    }
  }

  /// 当前选中集：优先用户选择（且可看），否则默认第 1 集 / 第一集未锁定
  int _resolveSelectedEp(List<EpisodeItem> episodes) {
    final current = _selectedEp;
    if (current != null &&
        episodes.any((e) => e.epNum == current && !e.locked)) {
      return current;
    }
    if (episodes.isEmpty) return current ?? 1;
    for (final ep in episodes) {
      if (ep.epNum == 1 && !ep.locked) return ep.epNum;
    }
    for (final ep in episodes) {
      if (!ep.locked) return ep.epNum;
    }
    return episodes.first.epNum;
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    final state = ref.watch(videoDetailProvider(widget.id));
    final related = ref.watch(relatedVideosProvider(widget.id));

    return Scaffold(
      body: state.when(
        loading: () => const Scaffold(body: LoadingView()),
        error: (e, _) => Scaffold(
          body: ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(videoDetailProvider(widget.id)),
          ),
        ),
        data: (detail) => _buildDetail(context, detail, config, t, related),
      ),
    );
  }

  Widget _buildDetail(
    BuildContext context,
    VideoDetail detail,
    HgRuntimeConfig config,
    Translations t,
    AsyncValue<List<VideoCard>> related,
  ) {
    final cover = config.resolveCover(detail.cover ?? '');
    final episodes = detail.episodes ?? [];
    final selectedEp = _resolveSelectedEp(episodes);
    final savedProgress = _cachedProgress();
    final showContinueBadge = savedProgress != null &&
        (savedProgress.ep > 1 || savedProgress.positionMs > 0);
    final resumeEp = showContinueBadge
        ? resolveDetailResumeEpisode(savedProgress, episodes, null)
        : null;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 260,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                CoverImage(url: cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if ((detail.score ?? 0) > 0)
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          Text(' ${detail.score!.toStringAsFixed(1)}'),
                        ],
                      ),
                    const SizedBox(width: 16),
                    Text(
                      (detail.isFinished ?? false)
                          ? t.detail.finished
                          : t.detail.ongoing,
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () =>
                          _goPlayer(context, detail.id, selectedEp),
                      icon: const Icon(Icons.play_arrow),
                      label: Text(t.detail.play),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildInteractionBar(context, detail, selectedEp),
                if (detail.authorId != null) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => context.router
                        .pushPath('/author/${detail.authorId}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            '作者：${(detail.authorName ?? '').trim().isEmpty ? '${detail.authorId}' : detail.authorName!.trim()}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const Spacer(),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  detail.description ?? '',
                  style: const TextStyle(fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: (detail.tags ?? [])
                      .where((tag) => tag.trim().isNotEmpty)
                      .map(
                        (tag) => ActionChip(
                          label: Text(
                            tag,
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onPressed: () => _goTag(context, tag),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(child: SectionHeader(title: t.detail.episodes)),
              if (resumeEp != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ActionChip(
                    key: const Key('detail-continue-watching'),
                    avatar: const Icon(Icons.play_circle_outline, size: 16),
                    label: Text(
                      '${t.detail.continueWatching} · $resumeEp',
                      style: const TextStyle(fontSize: 11),
                    ),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () =>
                        _goPlayer(context, detail.id, resumeEp),
                  ),
                ),
            ],
          ),
        ),
        SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            childAspectRatio: 1.5,
          ),
          delegate: SliverChildBuilderDelegate((context, i) {
            final ep = episodes[i];
            final selected = ep.epNum == selectedEp;
            return Padding(
              padding: const EdgeInsets.all(4),
              child: Center(
                child: FilterPill(
                  label: '${ep.epNum}',
                  selected: selected,
                  enabled: !ep.locked,
                  onTap: () {
                    setState(() => _selectedEp = ep.epNum);
                    _goPlayer(context, detail.id, ep.epNum);
                  },
                ),
              ),
            );
          }, childCount: episodes.length),
        ),
        ...related.when<List<Widget>>(
          loading: () => const <Widget>[],
          error: (_, __) => const <Widget>[],
          data: (cards) {
            final list = cards.where((c) => c.id != detail.id).toList();
            if (list.isEmpty) return const <Widget>[];
            return [
              SliverToBoxAdapter(child: SectionHeader(title: t.detail.related)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.56,
                  ),
                  delegate: SliverChildBuilderDelegate((modeContext, i) {
                    final card = list[i];
                    return VideoCardTile(
                      card: card,
                      config: config,
                      onTap: () =>
                          context.router.pushPath('/detail/${card.id}'),
                    );
                  }, childCount: list.length),
                ),
              ),
            ];
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  /// 互动入口条：从详情 JSON 容错读取互动状态与评论数
  Widget _buildInteractionBar(
    BuildContext context,
    VideoDetail detail,
    int selectedEp,
  ) {
    final json = detail.toJson();
    final interaction = json['interaction'] is Map
        ? Map<String, dynamic>.from(json['interaction'] as Map)
        : json;
    return InteractionBar(
      videoId: detail.id,
      ep: selectedEp,
      initialLiked: _boolOf(interaction, const ['liked', 'is_liked']) ?? false,
      initialCollected:
          _boolOf(interaction, const ['collected', 'is_collected']) ?? false,
      initialMyScore:
          _doubleOf(interaction, const ['my_score', 'my_rating', 'myScore']) ??
          0,
      likeCount: detail.like,
      collectCount: detail.collect,
      averageScore: detail.score,
      commentCount: detail.commentCount,
      authorId: detail.authorId,
      authorName: detail.authorName,
      authorAvatar: detail.authorAvatar,
      title: detail.title,
      cover: detail.cover,
      score: detail.score,
      episodeCount: detail.episodeCount,
      categoryName: detail.cateId,
      tags: detail.tags,
      onCommentTap: () =>
          showCommentSheet(context, videoId: detail.id, ep: selectedEp),
    );
  }

  bool? _boolOf(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final v = json[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) {
        if (v == '1' || v.toLowerCase() == 'true') return true;
        if (v == '0' || v.toLowerCase() == 'false') return false;
      }
    }
    return null;
  }

  double? _doubleOf(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final v = json[key];
      if (v is num) return v.toDouble();
      if (v is String) {
        final parsed = double.tryParse(v.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  void _goPlayer(BuildContext context, String id, int ep) {
    context.router.pushPath('/play/$id/$ep').then((_) {
      // 从播放页返回后同步最新观看集，避免详情页仍停留在进入前的旧集
      _syncSelectedEpFromProgress();
    });
  }

  void _goTag(BuildContext context, String tag) {
    context.router.push(TagVideosRoute(tag: tag));
  }
}

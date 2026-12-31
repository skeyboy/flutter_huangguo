import 'dart:async';
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';

/// 桌面端推荐页：顶部宽屏 Banner 轮播 + 与移动端首页一致的分区轨道。
///
/// 点击 Banner / 视频卡片 / 专题卡片会更新 [browseSelectionProvider]，
/// 由主壳右侧详情列展示；分区「更多」按移动端语义打开对应次级页面
/// （分区更多分页列表 / 三榜单 / 专题列表），由详情列渲染并支持返回。
@RoutePage()
class BrowseRecommendPage extends ConsumerStatefulWidget {
  const BrowseRecommendPage({super.key});

  @override
  ConsumerState<BrowseRecommendPage> createState() =>
      _BrowseRecommendPageState();
}

class _BrowseRecommendPageState extends ConsumerState<BrowseRecommendPage> {
  HomeData? _home;
  String? _error;
  CacheService? _cache;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSnapshot();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// 同步恢复上次首页快照，冷启动/无网时也能立即看到内容。
  void _restoreSnapshot() {
    final cache = tryGet<CacheService>();
    if (cache == null) return;
    _cache = cache;
    try {
      final raw = cache.readHomeSnapshot();
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _home = HomeData.fromJson(decoded);
      }
    } catch (_) {
      // 快照损坏时忽略，等待网络数据
      _home = null;
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final home = await repo.home();
      if (!mounted) return;
      setState(() {
        _home = home;
        _error = null;
        _loading = false;
      });
      unawaited(_saveSnapshot(home));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // 有快照或已有数据时保留旧内容，仅首次无数据时展示错误页
        if (_home == null) _error = '$e';
      });
    }
  }

  Future<void> _saveSnapshot(HomeData home) async {
    final cache = _cache ?? tryGet<CacheService>();
    if (cache == null) return;
    try {
      await cache.writeHomeSnapshot(jsonEncode(home.toJson()));
    } catch (_) {
      // 忽略快照写入失败
    }
  }

  void _retry() {
    setState(() {
      _error = null;
      _loading = _home == null;
    });
    _load();
  }

  void _selectVideo(String id) {
    if (id.isEmpty) return;
    ref.read(browseSelectionProvider.notifier).select(VideoSelection(id));
  }

  void _selectTopic(String slug) {
    if (slug.isEmpty) return;
    ref.read(browseSelectionProvider.notifier).select(TopicSelection(slug));
  }

  void _openSectionMore(String type, String id, String title) {
    ref.read(browseSelectionProvider.notifier).select(
          SectionMoreSelection(type: type, id: id, title: title),
        );
  }

  void _openRank() {
    ref.read(browseSelectionProvider.notifier).select(const RankSelection());
  }

  @override
  Widget build(BuildContext context) {
    final home = _home;
    return Scaffold(
      body: home == null
          ? _loading
                ? const LoadingView()
                : ErrorView(message: _error, onRetry: _retry)
          : _buildContent(context, home),
    );
  }

  Widget _buildContent(BuildContext context, HomeData home) {
    final t = Translations.of(context);
    final config = runtimeConfigOrFallback();
    final selected = ref.watch(browseSelectionProvider);
    final selectedVideoId = selected is VideoSelection ? selected.id : null;
    final selectedTopicSlug = selected is TopicSelection ? selected.slug : null;

    final banners = home.banners ?? const <HomeBanner>[];
    final sections = _buildSections(
      t: t,
      config: config,
      home: home,
      selectedVideoId: selectedVideoId,
      selectedTopicSlug: selectedTopicSlug,
    );

    if (banners.isEmpty && sections.isEmpty) {
      return EmptyView(onRetry: _retry);
    }

    return CustomScrollView(
      key: const PageStorageKey('browse-recommend'),
      slivers: [
        if (banners.isNotEmpty)
          SliverToBoxAdapter(
            child: RepaintBoundary(
              child: _BannerCarousel(
                banners: banners,
                config: config,
                onTap: _selectVideo,
              ),
            ),
          ),
        SliverList.builder(
          itemCount: sections.length,
          itemBuilder: (context, index) =>
              RepaintBoundary(child: sections[index]()),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  /// 与移动端首页保持一致的分区顺序，空分区不渲染。
  List<Widget Function()> _buildSections({
    required Translations t,
    required HgRuntimeConfig config,
    required HomeData home,
    required String? selectedVideoId,
    required String? selectedTopicSlug,
  }) {
    final sections = <Widget Function()>[];

    void addVideoSection(
      String title,
      List<VideoCard>? cards,
      VoidCallback? onMore,
    ) {
      final list = cards ?? const <VideoCard>[];
      if (list.isEmpty) return;
      sections.add(
        () => _VideoRailSection(
          title: title,
          onMore: onMore,
          cards: list,
          config: config,
          selectedVideoId: selectedVideoId,
          onTapCard: _selectVideo,
        ),
      );
    }

    // 与移动端首页一致的分区「更多」目标
    addVideoSection(
      t.home.original,
      home.original,
      () => _openSectionMore('original', '0', t.home.original),
    );
    addVideoSection(
      t.home.featured,
      home.featured,
      () => _openSectionMore('featured', '0', t.home.featured),
    );
    addVideoSection(
      t.home.latest,
      home.latest,
      () => _openSectionMore('latest', '0', t.home.latest),
    );
    addVideoSection(t.home.hot, home.hot, _openRank);

    final topics = home.topicRec ?? const <TopicLite>[];
    if (topics.isNotEmpty) {
      sections.add(
        () => _TopicRailSection(
          title: t.home.topics,
          onMore: () => _openMoreTab(context, 3),
          topics: topics,
          config: config,
          selectedTopicSlug: selectedTopicSlug,
          onTapTopic: _selectTopic,
        ),
      );
    }

    for (final cate in home.cateRec ?? const <CateRec>[]) {
      final cards = cate.videos ?? const <VideoCard>[];
      if (cards.isEmpty) continue;
      final rawName = (cate.cateName ?? '').trim();
      final title = rawName.isEmpty ? t.desktop.categoryRec : rawName;
      final cateId = cate.cateId;
      sections.add(
        () => _VideoRailSection(
          title: title,
          onMore: (cateId == null || cateId.isEmpty)
              ? null
              : () => _openSectionMore('cate', cateId, title),
          cards: cards,
          config: config,
          selectedVideoId: selectedVideoId,
          onTapCard: _selectVideo,
        ),
      );
    }

    return sections;
  }
}

/// 专题分区「更多」：桌面端已有顶部专题 Tab，直接切换，不重复开次级页。
void _openMoreTab(BuildContext context, int index) {
  if (TabsRouterScope.of(context) == null) return;
  AutoTabsRouter.of(context).setActiveIndex(index);
}

/// PC 宽屏 Banner 轮播：每 5 秒自动轮播（多张时）+ 左右箭头 + 指示点。
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({
    required this.banners,
    required this.config,
    required this.onTap,
  });

  final List<HomeBanner> banners;
  final HgRuntimeConfig config;
  final void Function(String id) onTap;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _restartAutoPlay();
  }

  @override
  void didUpdateWidget(covariant _BannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.banners.length) {
      _index = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
    if (oldWidget.banners.length != widget.banners.length) {
      _restartAutoPlay();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _restartAutoPlay() {
    _timer?.cancel();
    _timer = null;
    if (widget.banners.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _goNext());
  }

  void _goNext() {
    final count = widget.banners.length;
    if (!mounted || !_controller.hasClients || count <= 1) return;
    _controller.animateToPage(
      (_index + 1) % count,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOut,
    );
  }

  void _goPrev() {
    final count = widget.banners.length;
    if (!mounted || !_controller.hasClients || count <= 1) return;
    _controller.animateToPage(
      (_index - 1 + count) % count,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    if (banners.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = (constraints.maxWidth * 0.24)
            .clamp(220.0, 280.0)
            .toDouble();
        return Column(
          children: [
            SizedBox(
              height: height + 16,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _controller,
                    itemCount: banners.length,
                    onPageChanged: (i) {
                      if (mounted && i != _index) setState(() => _index = i);
                    },
                    itemBuilder: (context, index) {
                      final banner = banners[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: _BannerCard(
                          banner: banner,
                          config: widget.config,
                          onTap: () {
                            final videoId = banner.videoId;
                            final id = (videoId != null && videoId.isNotEmpty)
                                ? videoId
                                : banner.id;
                            widget.onTap(id);
                          },
                        ),
                      );
                    },
                  ),
                  if (banners.length > 1) ...[
                    Positioned(
                      left: 26,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _BannerArrow(
                          icon: Icons.chevron_left,
                          onTap: _goPrev,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 26,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _BannerArrow(
                          icon: Icons.chevron_right,
                          onTap: _goNext,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (banners.length > 1)
              _BannerDots(count: banners.length, index: _index),
          ],
        );
      },
    );
  }
}

class _BannerArrow extends StatelessWidget {
  const _BannerArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.config,
    required this.onTap,
  });

  final HomeBanner banner;
  final HgRuntimeConfig config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = banner.title.trim();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CoverImage(
                url: config.resolveCover(banner.image ?? ''),
                memCacheWidth: 1600,
              ),
              if (title.isNotEmpty) ...[
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.4, 1.0],
                      colors: [Colors.transparent, Color(0xC0000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 18,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerDots extends StatelessWidget {
  const _BannerDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == index;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? scheme.primary : scheme.outlineVariant,
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    );
  }
}

/// 分区标题 + 可选「更多」入口。
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onMore});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (onMore != null)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onMore,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.home.more,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: scheme.onSurfaceVariant,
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

/// 视频分区：PC 宽屏横向轨道，卡片宽度固定，视口越宽可见卡片越多。
class _VideoRailSection extends StatelessWidget {
  const _VideoRailSection({
    required this.title,
    required this.cards,
    required this.config,
    required this.selectedVideoId,
    required this.onTapCard,
    this.onMore,
  });

  final String title;
  final VoidCallback? onMore;
  final List<VideoCard> cards;
  final HgRuntimeConfig config;
  final String? selectedVideoId;
  final void Function(String id) onTapCard;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title, onMore: onMore),
        SizedBox(
          height: 268,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final card = cards[index];
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: RepaintBoundary(
                  child: _VideoPosterCard(
                    card: card,
                    config: config,
                    selected: selectedVideoId == card.id,
                    onTap: () => onTapCard(card.id),
                    onPlayNow: () => context.router.root.push(
                      PlayerRoute(id: card.id, ep: 1),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 竖版海报卡片：竖版封面 + 标题 + 集数/评分/热度，带 hover 与选中态。
class _VideoPosterCard extends StatefulWidget {
  const _VideoPosterCard({
    required this.card,
    required this.config,
    required this.selected,
    required this.onTap,
    required this.onPlayNow,
  });

  final VideoCard card;
  final HgRuntimeConfig config;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onPlayNow;

  @override
  State<_VideoPosterCard> createState() => _VideoPosterCardState();
}

class _VideoPosterCardState extends State<_VideoPosterCard> {
  bool _hover = false;
  static const double _width = 152;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final card = widget.card;
    final episodeCount = card.episodeCount ?? 0;
    final score = card.score ?? 0;
    final hot = card.hot ?? 0;
    return Tooltip(
      message: t.desktop.mouseCardMenu,
      child: GestureDetector(
        onSecondaryTapUp: (details) => handleDesktopCardSecondaryTap(
          context,
          details.globalPosition,
          onPlayNow: widget.onPlayNow,
          onShowDetail: widget.onTap,
        ),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _width,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: widget.selected
                    ? scheme.primaryContainer.withValues(alpha: 0.45)
                    : _hover
                    ? scheme.surfaceContainerHigh
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: widget.selected
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CoverImage(
                            url: widget.config.resolveCover(
                              card.cover ?? card.image ?? '',
                            ),
                            memCacheWidth: 456,
                            memCacheHeight: 608,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.6, 1.0],
                                colors: [Colors.transparent, Color(0x99000000)],
                              ),
                            ),
                          ),
                          if (episodeCount > 0)
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.62),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$episodeCount ${t.desktop.episodes}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    card.title.trim().isEmpty ? card.id : card.title.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (score > 0) ...[
                        Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: Colors.amber.shade700,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          score.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (hot > 0)
                        Flexible(
                          child: Text(
                            '${formatCompactCount(context, hot)} ${t.desktop.views}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 专题分区：横版封面 + 标题 + 作品数。
class _TopicRailSection extends StatelessWidget {
  const _TopicRailSection({
    required this.title,
    required this.topics,
    required this.config,
    required this.selectedTopicSlug,
    required this.onTapTopic,
    this.onMore,
  });

  final String title;
  final VoidCallback? onMore;
  final List<TopicLite> topics;
  final HgRuntimeConfig config;
  final String? selectedTopicSlug;
  final void Function(String slug) onTapTopic;

  static const double _cardWidth = 190;

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title, onMore: onMore),
        SizedBox(
          height: 182,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: topics.length,
            itemBuilder: (context, index) {
              final topic = topics[index];
              final slug = topic.slug;
              final canOpen = slug != null && slug.isNotEmpty;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: RepaintBoundary(
                  child: _TopicCard(
                    topic: topic,
                    config: config,
                    selected: canOpen && selectedTopicSlug == slug,
                    enabled: canOpen,
                    onTap: canOpen ? () => onTapTopic(slug) : null,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TopicCard extends StatefulWidget {
  const _TopicCard({
    required this.topic,
    required this.config,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final TopicLite topic;
  final HgRuntimeConfig config;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  State<_TopicCard> createState() => _TopicCardState();
}

class _TopicCardState extends State<_TopicCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final topic = widget.topic;
    final count = topic.videoCount ?? 0;
    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: _TopicRailSection._cardWidth,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: widget.selected
                ? scheme.primaryContainer.withValues(alpha: 0.45)
                : _hover
                ? scheme.surfaceContainerHigh
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: widget.selected
                ? Border.all(color: scheme.primary, width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: double.infinity,
                  height: 100,
                  child: CoverImage(
                    url: widget.config.resolveCover(topic.cover ?? ''),
                    memCacheWidth: 570,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                topic.title.trim().isEmpty ? topic.id : topic.title.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(height: 2),
                Text(
                  '$count ${t.desktop.topicWorks}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

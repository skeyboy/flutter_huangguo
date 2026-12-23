import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';
import '../../widgets/hg_icons.dart';
import '../../widgets/video_card.dart';

/// 首页：焦点图 + 原创 / 精选 / 上新 / 热播 / 专题 / 分类推荐分区。
///
/// 作为 [MainShellPage] 的嵌套 Tab 路由（`HomeRoute`）由 AutoTabsRouter 承载。
/// - initState 先同步读取本地快照立即渲染，再后台拉取最新数据并回写快照；
/// - 使用 CustomScrollView + SliverList.builder 让离屏分区不 build；
/// - 网络失败且无快照时才展示错误页，有快照则保留旧内容。
@RoutePage()
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  HomeData? _home;
  String? _error;
  CacheService? _cache;

  @override
  void initState() {
    super.initState();
    _restoreSnapshot();
    _load();
  }

  /// 同步读取上次首页快照，保证冷启动/无网时先看到内容
  void _restoreSnapshot() {
    try {
      final cache = GetIt.I<CacheService>();
      _cache = cache;
      final raw = cache.readHomeSnapshot();
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _home = HomeData.fromJson(decoded);
      }
    } catch (_) {
      // 快照损坏或缓存服务不可用时忽略，等待网络数据
      _home = null;
    }
  }

  /// 拉取首页聚合数据（repository 内部已含官网解析失败时用榜单 + 推荐兜底）
  Future<void> _load() async {
    try {
      final repo = GetIt.I<HuangguoRepository>();
      // 站点配置拉取不阻塞首页，失败用默认值兜底
      repo.applySiteConfig().catchError((_) {});
      final home = await repo.home();
      if (!mounted) return;
      setState(() {
        _home = home;
        _error = null;
      });
      unawaited(_saveSnapshot(home));
    } catch (e) {
      if (!mounted) return;
      // 有快照时保留缓存内容，仅无任何数据时展示错误页
      if (_home == null) {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _saveSnapshot(HomeData home) async {
    final cache = _cache;
    if (cache == null) return;
    try {
      await cache.writeHomeSnapshot(jsonEncode(home.toJson()));
    } catch (_) {
      // 忽略快照写入失败
    }
  }

  Future<void> _refresh() => _load();

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    final media = MediaQuery.of(context);
    // 刘海/挖孔高度：优先取 padding，AppBar 已消费掉时回退到 viewPadding
    final topInset = math.max(media.padding.top, media.viewPadding.top);
    final home = _home;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t.appName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: t.search.hint,
            icon: const HgIcon(HgIcons.search, size: 23),
            onPressed: () => context.router.pushPath('/search'),
          ),
          IconButton(
            icon: const Badge(
              smallSize: 8,
              child: HgIcon(HgIcons.message, size: 23),
            ),
            onPressed: () => context.router.pushPath('/messages'),
          ),
        ],
      ),
      body: home == null
          ? _buildPlaceholder(t)
          : _buildContent(context, t, config, home, topInset),
    );
  }

  Widget _buildPlaceholder(Translations t) {
    final error = _error;
    if (error == null) return const LoadingView();
    return ErrorView(
      message: error.isEmpty ? t.common.error : error,
      onRetry: _retry,
    );
  }

  Widget _buildContent(
    BuildContext context,
    Translations t,
    HgRuntimeConfig config,
    HomeData home,
    double topInset,
  ) {
    final banners = home.banners ?? const <HomeBanner>[];
    final original = home.original ?? const <VideoCard>[];
    final featured = home.featured ?? const <VideoCard>[];
    final latest = home.latest ?? const <VideoCard>[];
    final hot = home.hot ?? const <VideoCard>[];
    final topics = home.topicRec ?? const <TopicLite>[];
    final cates = (home.cateRec ?? const <CateRec>[])
        .where((c) => (c.videos ?? const <VideoCard>[]).isNotEmpty)
        .toList();

    void openDetail(VideoCard card) {
      context.router.pushPath('/detail/${card.id}');
    }

    // 每个分区用闭包延迟构造，配合 SliverList.builder 实现离屏不 build
    final sections = <Widget Function()>[];

    if (original.isNotEmpty) {
      sections.add(
        () => _VideoRailSection(
          title: t.home.original,
          cards: original,
          config: config,
          onMore: () => context.router.push(
            SectionMoreRoute(
              type: 'original',
              id: '0',
              title: t.home.original,
            ),
          ),
          onTapCard: openDetail,
        ),
      );
    }

    if (featured.isNotEmpty) {
      sections.add(
        () => _VideoRailSection(
          title: t.home.featured,
          cards: featured,
          config: config,
          onMore: () => context.router.push(
            SectionMoreRoute(
              type: 'featured',
              id: '0',
              title: t.home.featured,
            ),
          ),
          onTapCard: openDetail,
        ),
      );
    }

    if (latest.isNotEmpty) {
      sections.add(
        () => _VideoRailSection(
          title: t.home.latest,
          cards: latest,
          config: config,
          onMore: () => context.router.push(
            SectionMoreRoute(
              type: 'latest',
              id: '0',
              title: t.home.latest,
            ),
          ),
          onTapCard: openDetail,
        ),
      );
    }

    if (hot.isNotEmpty) {
      sections.add(
        () => _VideoRailSection(
          title: t.home.hot,
          cards: hot,
          config: config,
          onMore: () => context.router.pushPath('/rank'),
          onTapCard: openDetail,
        ),
      );
    }

    if (topics.isNotEmpty) {
      sections.add(
        () => _TopicRailSection(
          title: t.home.topics,
          topics: topics,
          config: config,
          onMore: () => context.router.pushPath('/topic'),
          onTapTopic: (topic) {
            final slug = topic.slug;
            if (slug == null || slug.isEmpty) return;
            context.router.pushPath('/topic/$slug');
          },
        ),
      );
    }

    for (final cate in cates) {
      final cards = cate.videos ?? const <VideoCard>[];
      final cateId = cate.cateId;
      final rawName = (cate.cateName ?? '').trim();
      final cateTitle = rawName.isEmpty ? t.home.more : rawName;
      sections.add(
        () => _VideoRailSection(
          title: cateTitle,
          cards: cards,
          config: config,
          onMore: (cateId == null || cateId.isEmpty)
              ? null
              : () => context.router.push(
                    SectionMoreRoute(
                      type: 'cate',
                      id: cateId,
                      title: cateTitle,
                    ),
                  ),
          onTapCard: openDetail,
        ),
      );
    }

    final hasContent = banners.isNotEmpty || sections.isNotEmpty;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    // Scaffold + AppBar 已让出顶部状态栏安全区；SafeArea(bottom) 兜底底部手势区
    return SafeArea(
      top: false,
      child: hasContent
          ? RefreshIndicator(
              onRefresh: _refresh,
              // 加载圈位移基于刘海/挖孔高度计算，确保位于状态栏下方不被遮挡；
              // 滚动容器顶部已由 AppBar 让出安全区，故 edgeOffset 不再重复叠加。
              displacement: topInset + 40,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                slivers: [
                  if (banners.isNotEmpty)
                    SliverToBoxAdapter(
                      child: RepaintBoundary(
                        child: _BannerCarousel(
                          banners: banners,
                          config: config,
                        ),
                      ),
                    ),
                  SliverList.builder(
                    itemCount: sections.length,
                    itemBuilder: (context, index) =>
                        RepaintBoundary(child: sections[index]()),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: 16 + bottomPadding),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _refresh,
              displacement: topInset + 40,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 320, child: EmptyView()),
                ],
              ),
            ),
    );
  }
}

/// 焦点图轮播：PageView 横滑 + 每 5 秒自动轮播（单张时不轮播）
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.banners, required this.config});

  final List<HomeBanner> banners;
  final HgRuntimeConfig config;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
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
      if (_controller.hasClients) {
        _controller.jumpToPage(0);
      }
    }
    if (oldWidget.banners.length != widget.banners.length) {
      _restartAutoPlay();
    }
  }

  void _restartAutoPlay() {
    _timer?.cancel();
    _timer = null;
    if (widget.banners.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      final count = widget.banners.length;
      if (count <= 1) return;
      final next = (_index + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    if (banners.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = ((width - 32) * 0.5).clamp(140.0, 200.0).toDouble();
        return Column(
          children: [
            SizedBox(
              height: height,
              child: PageView.builder(
                controller: _controller,
                itemCount: banners.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, index) {
                  final banner = banners[index];
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: _BannerCard(
                      banner: banner,
                      config: widget.config,
                      onTap: () {
                        final videoId = banner.videoId;
                        final id = (videoId != null && videoId.isNotEmpty)
                            ? videoId
                            : banner.id;
                        if (id.isEmpty) return;
                        context.router.pushPath('/detail/$id');
                      },
                    ),
                  );
                },
              ),
            ),
            if (banners.length > 1) _BannerDots(count: banners.length, index: _index),
          ],
        );
      },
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
    final url = config.resolveCover(banner.image ?? '');
    final title = banner.title.trim();
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(url: url, memCacheWidth: 960),
            if (title.isNotEmpty) ...[
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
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
            width: active ? 16 : 6,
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

/// 横向作品卡片分区（SectionHeader + 横向 ListView.builder）
class _VideoRailSection extends StatelessWidget {
  const _VideoRailSection({
    required this.title,
    required this.cards,
    required this.config,
    required this.onTapCard,
    this.onMore,
  });

  final String title;
  final List<VideoCard> cards;
  final HgRuntimeConfig config;
  final void Function(VideoCard card) onTapCard;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, onMore: onMore),
        SizedBox(
          height: 212,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollCacheExtent: const ScrollCacheExtent.pixels(400),
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final card = cards[index];
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: RepaintBoundary(
                  child: VideoCardTile(
                    card: card,
                    config: config,
                    width: 120,
                    onTap: () => onTapCard(card),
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

/// 专题横向小卡分区（横版封面 + 标题 + 作品数）
class _TopicRailSection extends StatelessWidget {
  const _TopicRailSection({
    required this.title,
    required this.topics,
    required this.config,
    required this.onTapTopic,
    this.onMore,
  });

  final String title;
  final List<TopicLite> topics;
  final HgRuntimeConfig config;
  final void Function(TopicLite topic) onTapTopic;
  final VoidCallback? onMore;

  static const double _cardWidth = 160;
  static const double _coverHeight = 90;

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) return const SizedBox.shrink();
    final subColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, onMore: onMore),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollCacheExtent: const ScrollCacheExtent.pixels(400),
            itemCount: topics.length,
            itemBuilder: (context, index) {
              final topic = topics[index];
              final cover = config.resolveCover(topic.cover ?? '');
              final slug = topic.slug;
              final canOpen = slug != null && slug.isNotEmpty;
              final count = topic.videoCount ?? 0;
              final name = topic.title.trim();
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: RepaintBoundary(
                  child: GestureDetector(
                    onTap: canOpen ? () => onTapTopic(topic) : null,
                    child: SizedBox(
                      width: _cardWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: _cardWidth,
                              height: _coverHeight,
                              child: CoverImage(url: cover, memCacheWidth: 420),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            name.isEmpty ? topic.id : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (count > 0)
                            Text(
                              '$count 部作品',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: subColor),
                            ),
                        ],
                      ),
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

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/browse/browse_list_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/widgets/common.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(FallbackClient fallback, EdgeClient edge, HgRuntimeConfig config)
      : super(fallback, edge, config);

  HomeData data = const HomeData();
  bool fail = false;

  @override
  Future<HomeData> home() async {
    if (fail) throw StateError('network down');
    return data;
  }
}

VideoCard _card(String id, String title) => VideoCard(
      id: id,
      title: title,
      cover: '',
      score: 8.5,
      episodeCount: 12,
      hot: 12000,
    );

HomeData _sampleHome() => HomeData(
      banners: [
        HomeBanner(
          id: 'banner-1',
          videoId: 'banner-video-1',
          title: '焦点横幅一',
          image: '',
        ),
        HomeBanner(id: 'banner-2', videoId: null, title: '焦点横幅二', image: ''),
      ],
      original: [_card('orig-1', '原创作品甲')],
      featured: [_card('feat-1', '精选作品乙')],
      latest: [_card('late-1', '上新作品丙')],
      hot: [_card('hot-1', '热播作品丁')],
      topicRec: [
        TopicLite(
          id: 't1',
          title: '深夜悬疑专题',
          slug: 'night-mystery',
          videoCount: 5,
        ),
      ],
      cateRec: [
        CateRec(cateId: '1', cateName: '悬疑', videos: [_card('cate-1', '悬疑剧')]),
        CateRec(cateId: '2', cateName: '', videos: [_card('cate-2', '默认分类剧')]),
        CateRec(cateId: '3', cateName: '空分类', videos: const []),
      ],
    );

Future<(_FakeRepo, CacheService)> _setup({String? snapshot}) async {
  await GetIt.I.reset();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  final repo = _FakeRepo(fallback, edge, config)..data = _sampleHome();
  final cache = CacheService(prefs);
  if (snapshot != null) {
    await cache.writeHomeSnapshot(snapshot);
  }

  GetIt.I
    ..registerSingleton<HuangguoRepository>(repo)
    ..registerSingleton<CacheService>(cache)
    ..registerSingleton<HgRuntimeConfig>(config)
    ..registerSingleton<TokenStore>(store);
  return (repo, cache);
}

Future<ProviderContainer> _pumpRecommend(WidgetTester tester) async {
  // 宽屏 + 足够高度，确保懒加载 Sliver 分区在测试视口内全部可见
  tester.view.physicalSize = const Size(1280, 3400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const BrowseRecommendPage(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('Banner 展示且点击优先使用 videoId，其次回退 id', (tester) async {
    await _setup();
    final container = await _pumpRecommend(tester);

    expect(find.text('焦点横幅一'), findsOneWidget);
    await tester.tap(find.text('焦点横幅一'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'banner-video-1'),
    );

    // 右箭头切到第二张 Banner；其 videoId 为空，应回退使用 banner.id
    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('焦点横幅二'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'banner-2'),
    );
  });

  testWidgets('多张 Banner 每 5 秒自动轮播', (tester) async {
    await _setup();
    final container = await _pumpRecommend(tester);

    expect(find.text('焦点横幅一'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('焦点横幅一'), findsNothing);
    await tester.tap(find.text('焦点横幅二'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'banner-2'),
    );
  });

  testWidgets('分区标题与卡片按移动端顺序展示，空分区不渲染', (tester) async {
    await _setup();
    await _pumpRecommend(tester);

    for (final title in [
      '原创精选',
      '精选推荐',
      '最近上新',
      '热播榜单',
      '专题精选',
      '悬疑',
      '分类推荐',
    ]) {
      expect(find.text(title), findsOneWidget, reason: '缺少分区 $title');
    }
    expect(find.text('空分类'), findsNothing);

    for (final cardTitle in [
      '原创作品甲',
      '精选作品乙',
      '上新作品丙',
      '热播作品丁',
      '深夜悬疑专题',
      '悬疑剧',
      '默认分类剧',
    ]) {
      expect(find.text(cardTitle), findsOneWidget, reason: '缺少卡片 $cardTitle');
    }
    expect(find.text('5 部作品'), findsOneWidget);

    // 原创 / 精选 / 上新 / 热播 / 专题 / 两个有 cateId 的分类分区有「更多」，空分类没有
    expect(find.text('更多'), findsNWidgets(7));
  });

  testWidgets('点击视频卡片与专题卡片更新 browseSelectionProvider',
      (tester) async {
    await _setup();
    final container = await _pumpRecommend(tester);

    await tester.tap(find.text('原创作品甲'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'orig-1'),
    );

    await tester.tap(find.text('深夜悬疑专题'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<TopicSelection>().having((s) => s.slug, 'slug', 'night-mystery'),
    );
  });

  testWidgets('快照先回显，网络失败时保留旧内容', (tester) async {
    final home = _sampleHome();
    final (repo, cache) = await _setup(
      snapshot: jsonEncode(home.toJson()),
    );
    repo.fail = true;

    await _pumpRecommend(tester);
    expect(find.text('焦点横幅一'), findsOneWidget);
    expect(find.text('原创作品甲'), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
    expect(cache.readHomeSnapshot(), isNotNull);
  });

  testWidgets('无快照且加载失败展示 ErrorView，空数据展示 EmptyView',
      (tester) async {
    final (repo, _) = await _setup();
    repo.fail = true;
    await _pumpRecommend(tester);
    expect(find.byType(ErrorView), findsOneWidget);

    repo.fail = false;
    repo.data = const HomeData();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(EmptyView), findsOneWidget);
  });

  testWidgets('分区「更多」按移动端语义打开对应次级页面', (tester) async {
    await _setup();
    final container = await _pumpRecommend(tester);

    Future<void> tapMore(String sectionTitle) async {
      final header = find.ancestor(
        of: find.text(sectionTitle),
        matching: find.byType(Row),
      );
      await tester.tap(
        find.descendant(of: header, matching: find.text('更多')).first,
      );
      await tester.pumpAndSettle();
    }

    await tapMore('原创精选');
    expect(
      container.read(browseSelectionProvider),
      isA<SectionMoreSelection>()
          .having((s) => s.type, 'type', 'original')
          .having((s) => s.id, 'id', '0')
          .having((s) => s.title, 'title', '原创精选'),
    );
    container.read(browseSelectionProvider.notifier).pop();
    await tester.pumpAndSettle();
    expect(container.read(browseSelectionProvider), isNull);

    await tapMore('精选推荐');
    expect(
      container.read(browseSelectionProvider),
      isA<SectionMoreSelection>().having((s) => s.type, 'type', 'featured'),
    );
    container.read(browseSelectionProvider.notifier).clear();

    await tapMore('最近上新');
    expect(
      container.read(browseSelectionProvider),
      isA<SectionMoreSelection>().having((s) => s.type, 'type', 'latest'),
    );
    container.read(browseSelectionProvider.notifier).clear();

    await tapMore('热播榜单');
    expect(
      container.read(browseSelectionProvider),
      isA<RankSelection>(),
    );
    container.read(browseSelectionProvider.notifier).clear();

    await tapMore('悬疑');
    expect(
      container.read(browseSelectionProvider),
      isA<SectionMoreSelection>()
          .having((s) => s.type, 'type', 'cate')
          .having((s) => s.id, 'id', '1')
          .having((s) => s.title, 'title', '悬疑'),
    );
  });
}

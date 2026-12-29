import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/author/author_page.dart';
import 'package:hg_desktop/src/features/browse/section_more_page.dart';
import 'package:hg_desktop/src/features/rank/rank_page.dart';
import 'package:hg_desktop/src/features/tag/tag_videos_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

VideoCard _card(String id, String title) => VideoCard(
      id: id,
      title: title,
      cover: '',
      score: 8.5,
      episodeCount: 12,
    );

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(super.fallback, super.edge, super.config);

  final List<String> rankCalls = [];
  final List<String> tagCalls = [];
  final List<String> cateCalls = [];

  @override
  Future<Paged<VideoCard>> originalVideos(int page, {int size = 12}) async =>
      Paged(
        items: [_card('orig-1', '原创作品甲')],
        page: page,
        pages: 1,
        total: 1,
      );

  @override
  Future<Paged<VideoCard>> videosByCate(String cateId, int page) async {
    cateCalls.add(cateId);
    return Paged(
      items: [_card('cate-$cateId', '分类作品$cateId')],
      page: page,
      pages: 1,
      total: 1,
    );
  }

  @override
  Future<List<RankItem>> ranks(String type) async {
    rankCalls.add(type);
    return [
      RankItem(
        rank: 1,
        videoId: 'rank-$type-1',
        title: '榜首作品-$type',
        score: 9.1,
      ),
    ];
  }

  @override
  Future<Paged<VideoCard>> videosByTag(
    String tag,
    int page, {
    int size = 20,
  }) async {
    tagCalls.add(tag);
    return Paged(
      items: [_card('tag-1', '标签作品甲')],
      page: page,
      pages: 1,
      total: 1,
    );
  }

  @override
  Future<AuthorProfile> author(String uid) async => AuthorProfile(
        id: int.tryParse(uid) ?? 7,
        nickname: '测试作者',
        sign: '专注悬疑短剧',
      );

  @override
  Future<AuthorStats> authorStats(String uid) async => AuthorStats(
        userId: int.tryParse(uid) ?? 7,
        videoCount: 3,
        followers: 120,
      );

  @override
  Future<Paged<VideoCard>> authorVideos(
    String uid,
    int page, {
    int size = 20,
  }) async =>
      Paged(
        items: [_card('author-1', '作者作品甲')],
        page: page,
        pages: 1,
        total: 1,
      );
}

Future<_FakeRepo> _setup() async {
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
  final repo = _FakeRepo(fallback, edge, config);
  GetIt.I.registerSingleton<HuangguoRepository>(repo);
  return repo;
}

Future<ProviderContainer> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(1200, 900);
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
          home: page,
        ),
      ),
    ),
  );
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

  testWidgets('分区更多页加载对应类型作品并支持点击与返回',
      (tester) async {
    await _setup();
    final container = await _pump(
      tester,
      const SectionMorePage(type: 'original', id: '0', title: '原创精选'),
    );

    expect(find.text('原创精选'), findsOneWidget);
    expect(find.text('原创作品甲'), findsOneWidget);
    await tester.tap(find.text('原创作品甲'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'orig-1'),
    );
  });

  testWidgets('分区更多页按分类 id 加载', (tester) async {
    final repo = await _setup();
    await _pump(
      tester,
      const SectionMorePage(type: 'cate', id: '42', title: '悬疑'),
    );
    expect(repo.cateCalls, contains('42'));
    expect(find.text('分类作品42'), findsOneWidget);
  });

  testWidgets('榜单页支持三榜切换并打开作品详情', (tester) async {
    final repo = await _setup();
    final container = await _pump(tester, const RankPage());

    expect(find.text('榜首作品-hot'), findsOneWidget);
    await tester.tap(find.text('推荐榜'));
    await tester.pumpAndSettle();
    expect(repo.rankCalls, contains('recommend'));
    expect(find.text('榜首作品-recommend'), findsOneWidget);

    await tester.tap(find.text('榜首作品-recommend'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'rank-recommend-1'),
    );
  });

  testWidgets('标签页加载作品并打开详情', (tester) async {
    final repo = await _setup();
    final container = await _pump(tester, const TagVideosPage(tag: '悬疑'));

    expect(find.text('#悬疑'), findsOneWidget);
    expect(repo.tagCalls, contains('悬疑'));
    expect(find.text('标签作品甲'), findsOneWidget);
    await tester.tap(find.text('标签作品甲'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'tag-1'),
    );
  });

  testWidgets('作者页展示资料与作品并打开详情', (tester) async {
    await _setup();
    final container = await _pump(tester, const AuthorPage(id: '7'));

    expect(find.text('测试作者'), findsWidgets);
    expect(find.text('作者作品甲'), findsOneWidget);
    await tester.tap(find.text('作者作品甲'));
    await tester.pumpAndSettle();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'author-1'),
    );
  });

  test('详情列 selection 历史栈支持从次级页面返回上级', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(browseSelectionProvider.notifier);

    notifier.select(const VideoSelection('v1'));
    notifier.select(const TagSelection('悬疑'));
    expect(container.read(browseSelectionProvider), isA<TagSelection>());

    notifier.pop();
    expect(
      container.read(browseSelectionProvider),
      isA<VideoSelection>().having((s) => s.id, 'id', 'v1'),
    );
    notifier.pop();
    expect(container.read(browseSelectionProvider), isNull);
  });
}

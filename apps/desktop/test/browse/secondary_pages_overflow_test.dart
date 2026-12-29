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
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 次级页面在窄详情列下的布局回归：不得出现 RenderFlex overflow。
class _OverflowRepo extends HuangguoRepository {
  _OverflowRepo(super.fallback, super.edge, super.config);

  VideoCard _card(String id) => VideoCard(
        id: id,
        title: '原创作品甲是一个比较长的标题用来测试换行溢出情况',
        cover: '',
        score: 8.5,
        episodeCount: 12,
        hot: 12345,
        badge: '独家',
      );

  @override
  Future<Paged<VideoCard>> originalVideos(int page, {int size = 12}) async =>
      Paged(items: [_card('o1')], page: 1, pages: 1, total: 1);

  @override
  Future<Paged<VideoCard>> videosByTag(
    String tag,
    int page, {
    int size = 20,
  }) async =>
      Paged(items: [_card('t1')], page: 1, pages: 1, total: 1);

  @override
  Future<List<RankItem>> ranks(String type) async => [
        RankItem(
          rank: 1,
          videoId: 'r1',
          title: '榜首作品是一个比较长的标题用来测试换行情况',
          cateName: '悬疑',
          episodeCount: 36,
          isFinished: true,
          score: 9.2,
          metricLabel: '热度',
          metricValue: 123456,
        ),
      ];

  @override
  Future<AuthorProfile> author(String uid) async => const AuthorProfile(
        id: 7,
        nickname: '测试作者',
        sign: '专注悬疑短剧',
      );

  @override
  Future<Paged<VideoCard>> authorVideos(
    String uid,
    int page, {
    int size = 20,
  }) async =>
      Paged(items: [_card('a1')], page: 1, pages: 1, total: 1);
}

Future<void> _setup() async {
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
  GetIt.I.registerSingleton<HuangguoRepository>(
    _OverflowRepo(fallback, edge, config),
  );
}

Future<void> _expectNoOverflow(
  WidgetTester tester,
  double width,
  Widget page,
) async {
  final errors = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(details.exceptionAsString());
  addTearDown(() => FlutterError.onError = previous);

  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: page,
        ),
      ),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(errors, isEmpty, reason: '${page.runtimeType} @ ${width}px 出现布局异常');
}

void main() {
  setUpAll(() async => await LocaleSettings.setLocale(AppLocale.zh));
  tearDown(() async => await GetIt.I.reset());

  for (final width in <double>[680, 520, 420]) {
    testWidgets('分区更多页 @ ${width}px 无溢出', (tester) async {
      await _setup();
      await _expectNoOverflow(
        tester,
        width,
        const SectionMorePage(type: 'original', id: '0', title: '原创精选'),
      );
    });

    testWidgets('榜单页 @ ${width}px 无溢出', (tester) async {
      await _setup();
      await _expectNoOverflow(tester, width, const RankPage());
    });

    testWidgets('标签页 @ ${width}px 无溢出', (tester) async {
      await _setup();
      await _expectNoOverflow(tester, width, const TagVideosPage(tag: '悬疑'));
    });

    testWidgets('作者页 @ ${width}px 无溢出', (tester) async {
      await _setup();
      await _expectNoOverflow(tester, width, const AuthorPage(id: '7'));
    });
  }
}

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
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
  _FakeRepo(super.fallback, super.edge, super.config);

  final List<String> calls = <String>[];

  @override
  Future<Paged<VideoCard>> latest(int page) async {
    calls.add('latest:$page');
    return Paged<VideoCard>(
      items: [
        for (var i = 1; i <= 4; i++)
          VideoCard(
            id: 'late-$i',
            title: '上新作品$i',
            cover: '',
            episodeCount: 12,
            score: 8.5,
          ),
      ],
      page: page,
      pages: 1,
      total: 4,
    );
  }

  @override
  Future<List<RankItem>> ranks(String type) async {
    calls.add('ranks:$type');
    return [
      for (var i = 1; i <= 4; i++)
        RankItem(
          rank: i,
          videoId: 'hot-$i',
          title: '热播作品$i',
          cover: '',
          episodeCount: 10,
          score: 9.1,
          metricValue: 12000,
        ),
    ];
  }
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

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1280, 900),
}) async {
  tester.view.physicalSize = size;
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
          home: child,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async => await _setup());

  testWidgets('最近上新以 GridView 海报网格展示并可打开详情', (tester) async {
    final repo = GetIt.I<HuangguoRepository>() as _FakeRepo;
    await _pump(tester, const BrowseLatestPage());

    expect(tester.takeException(), isNull);
    expect(repo.calls, ['latest:1']);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(PosterGridCard), findsNWidgets(4));
    expect(find.text('上新作品1'), findsOneWidget);

    await tester.tap(find.text('上新作品1'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    expect(container.read(browseSelectionProvider), isA<VideoSelection>());
    expect(
      (container.read(browseSelectionProvider) as VideoSelection).id,
      'late-1',
    );
  });

  testWidgets('热播榜以 GridView 海报网格展示并可打开详情', (tester) async {
    final repo = GetIt.I<HuangguoRepository>() as _FakeRepo;
    await _pump(tester, const BrowseHotPage());

    expect(tester.takeException(), isNull);
    expect(repo.calls, ['ranks:hot']);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(PosterGridCard), findsNWidgets(4));
    expect(find.text('热播作品1'), findsOneWidget);

    await tester.tap(find.text('热播作品1'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    expect(
      (container.read(browseSelectionProvider) as VideoSelection).id,
      'hot-1',
    );
  });

  testWidgets('窄宽度下 GridView 不产生布局溢出', (tester) async {
    await _pump(tester, const BrowseLatestPage(), size: const Size(520, 720));
    expect(tester.takeException(), isNull);
    await _pump(tester, const BrowseHotPage(), size: const Size(420, 720));
    expect(tester.takeException(), isNull);
  });
}

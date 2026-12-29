import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _videoId = 'v-test';

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(FallbackClient fallback, EdgeClient edge, HgRuntimeConfig config)
      : super(fallback, edge, config);

  @override
  Future<VideoDetail> detail(String id) async => VideoDetail(
        id: id,
        title: '测试作品',
        episodes: const [
          EpisodeItem(epNum: 1, status: 1),
          EpisodeItem(epNum: 2, status: 1),
          EpisodeItem(epNum: 3, status: 0),
        ],
      );

  @override
  Future<Paged<VideoCard>> related(
    String id,
    int page, {
    int size = 8,
  }) async =>
      Paged<VideoCard>(
        items: const [],
        page: page,
        pages: 1,
        total: 0,
      );
}

/// 用无原生依赖的占位页替代真实 PlayerPage，避免 media_kit 初始化。
class _StubPlayerPage extends StatelessWidget {
  const _StubPlayerPage({required this.id, required this.ep});

  final String id;
  final int ep;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Text('player:$id:$ep')),
      );
}

class _DeclarativeDetailHost extends StatelessWidget {
  const _DeclarativeDetailHost();

  @override
  Widget build(BuildContext context) => AutoRouter.declarative(
        routes: (_) => [VideoDetailRoute(id: _videoId)],
      );
}

final PageInfo _testShellPage = PageInfo(
  'TestShellRoute',
  builder: (_) => const _DeclarativeDetailHost(),
);

/// 复刻生产路由结构：declarative 详情列 + 根栈上的 PlayerRoute。
class _TestRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
        AutoRoute(
          path: '/',
          page: _testShellPage,
          initial: true,
          children: [
            AutoRoute(path: 'detail/:id', page: VideoDetailRoute.page),
          ],
        ),
        AutoRoute(path: '/play/:id/:ep', page: PlayerRoute.page),
      ];
}

Future<void> _pumpDetailApp(WidgetTester tester, _TestRouter router) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp.router(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        locale: const Locale('zh', 'CN'),
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: router.config(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('测试作品'), findsOneWidget);
}

void main() {
  late PageInfo originalPlayerPage;

  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
    SharedPreferences.setMockInitialValues({});
  });

  setUp(() async {
    await GetIt.I.reset();
    final prefs = await SharedPreferences.getInstance();
    final config = HgRuntimeConfig();
    final store = TokenStore(const FlutterSecureStorage(), prefs);
    final endpoints = EndpointResolver(config, store);
    final dio = Dio();
    final crypto = EdgeCrypto(scope: 'public');
    final edge = EdgeClient(
      dio,
      store,
      endpoints,
      crypto,
      crypto,
      crypto,
      crypto,
    );
    final fallback = FallbackClient(dio, config, edge, endpoints);
    GetIt.I
      ..registerSingleton<HuangguoRepository>(
        _FakeRepo(fallback, edge, config),
      )
      ..registerSingleton<HgRuntimeConfig>(config);

    originalPlayerPage = PlayerRoute.page;
    PlayerRoute.page = PageInfo(
      PlayerRoute.name,
      builder: (data) {
        final args = data.argsAs<PlayerRouteArgs>();
        return _StubPlayerPage(id: args.id, ep: args.ep);
      },
    );
  });

  tearDown(() {
    PlayerRoute.page = originalPlayerPage;
  });

  testWidgets('点击第 2 集直接以 ep=2 打开播放页并同步选中态', (tester) async {
    final router = _TestRouter();
    await _pumpDetailApp(tester, router);

    expect(find.text('player:$_videoId:1'), findsNothing);
    expect(find.byTooltip('播放'), findsWidgets);

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    expect(find.text('player:$_videoId:2'), findsOneWidget);
    expect(router.stack.last.name, 'PlayerRoute');
    expect(router.stack.last.routeData.argsAs<PlayerRouteArgs>().id, _videoId);
    expect(router.stack.last.routeData.argsAs<PlayerRouteArgs>().ep, 2);
    // 返回详情后，第 2 集保持选中并显示播放图标（另有一个属于「立即播放」按钮）
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.play_arrow_rounded), findsNWidgets(2));
  });

  testWidgets('锁定剧集点击不触发播放', (tester) async {
    final router = _TestRouter();
    await _pumpDetailApp(tester, router);
    final initialStackLength = router.stack.length;

    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();

    expect(find.textContaining('player:'), findsNothing);
    expect(router.stack, hasLength(initialStackLength));
  });

  testWidgets('立即播放按钮按当前选中集打开播放页', (tester) async {
    final router = _TestRouter();
    await _pumpDetailApp(tester, router);

    await tester.tap(find.text('立即播放'));
    await tester.pumpAndSettle();

    expect(find.text('player:$_videoId:1'), findsOneWidget);
    expect(router.stack.last.routeData.argsAs<PlayerRouteArgs>().ep, 1);
  });
}

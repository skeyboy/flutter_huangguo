import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_desktop/src/features/player/player_keys.dart';
import 'package:hg_desktop/src/features/player/player_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_desktop/src/shell/desktop_shell_page.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 全链路 fake 仓库：推荐卡片、详情剧集、播放解析都走真实 tryGet 注入链路。
class _FakeRepo extends HuangguoRepository {
  _FakeRepo(FallbackClient fallback, EdgeClient edge, HgRuntimeConfig config)
      : super(fallback, edge, config);

  final List<String> detailCalls = <String>[];
  final List<String> playbackCalls = <String>[];

  @override
  Future<HomeData> home() async => HomeData(
        banners: const [
          HomeBanner(id: 'b1', title: '焦点图', image: ''),
        ],
        original: const [
          VideoCard(id: 'v1', title: '卡片·v1', cover: ''),
          VideoCard(id: 'v2', title: '卡片·v2', cover: ''),
        ],
      );

  @override
  Future<VideoDetail> detail(String id) async {
    detailCalls.add(id);
    return VideoDetail(
      id: id,
      title: '详情·$id',
      cover: '',
      episodes: const [
        EpisodeItem(epNum: 1, status: 1),
        EpisodeItem(epNum: 2, status: 1),
        EpisodeItem(epNum: 3, status: 0),
      ],
    );
  }

  @override
  Future<Paged<VideoCard>> related(
    String id,
    int page, {
    int size = 8,
  }) async =>
      Paged<VideoCard>(items: const [], page: page, pages: 1, total: 0);

  @override
  Future<PlaybackInfo> playback(String id, int ep) async {
    playbackCalls.add('$id#$ep');
    return PlaybackInfo(url: 'https://cdn.example.com/$id/$ep.m3u8');
  }
}

Future<_FakeRepo> _registerDependencies() async {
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

  // 故意不注册 PlayerService：真实 PlayerPage 走 Unavailable 兜底，
  // 不初始化 media_kit 原生库，但仍完整经过路由 push/pop 与状态链路。
  GetIt.I
    ..registerSingleton<TokenStore>(store)
    ..registerSingleton<HuangguoRepository>(repo)
    ..registerSingleton<HgRuntimeConfig>(config);
  return repo;
}

Widget _buildApp(AppRouter router) => TranslationProvider(
      child: ProviderScope(
        child: MaterialApp.router(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router.config(),
        ),
      ),
    );

void _useDesktopWindow(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  testWidgets(
      '推荐卡片 → 详情列 → 点击剧集播放 → 返回后详情与选中集保持一致',
      (tester) async {
    _useDesktopWindow(tester);
    final repo = await _registerDependencies();
    final router = AppRouter();

    await tester.pumpWidget(_buildApp(router));
    await tester.pumpAndSettle();

    // 1. 推荐页卡片驱动右侧详情列
    expect(find.text('卡片·v1'), findsOneWidget);
    await tester.tap(find.text('卡片·v1'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoDetailPage), findsOneWidget);
    expect(find.text('详情·v1'), findsOneWidget);

    // 2. 详情列点击第 2 集 → 根路由栈覆盖打开播放页
    await tester.ensureVisible(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerPage), findsOneWidget);
    expect(find.byType(DesktopShellPage), findsNothing); // 已覆盖整个工作区
    expect(router.stack.last.name, PlayerRoute.name);
    var args = router.stack.last.routeData.argsAs<PlayerRouteArgs>();
    expect(args.id, 'v1');
    expect(args.ep, 2);
    // 测试未注册 PlayerService：真实 PlayerPage 走 Unavailable 兜底并展示提示
    expect(find.text('播放服务未初始化'), findsOneWidget);
    expect(repo.detailCalls, contains('v1'));

    // 3. 返回：播放页出栈，Shell 恢复且详情列仍指向同一作品
    await tester.tap(find.byKey(PlayerKeys.back));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerPage), findsNothing);
    expect(router.stack.where((r) => r.name == PlayerRoute.name), isEmpty);
    expect(find.byType(VideoDetailPage), findsOneWidget);
    expect(find.text('详情·v1'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final selection = container.read(browseSelectionProvider);
    expect(selection, isA<VideoSelection>());
    expect((selection! as VideoSelection).id, 'v1');

    // 4. 返回后再次「立即播放」仍按返回前选中的第 2 集播放
    await tester.ensureVisible(find.text('立即播放'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即播放'));
    await tester.pumpAndSettle();

    args = router.stack.last.routeData.argsAs<PlayerRouteArgs>();
    expect(args.id, 'v1');
    expect(args.ep, 2);
  });

  testWidgets('切换到另一作品后详情列与播放目标同步，不串作品', (tester) async {
    _useDesktopWindow(tester);
    final repo = await _registerDependencies();
    final router = AppRouter();

    await tester.pumpWidget(_buildApp(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('卡片·v2'));
    await tester.pumpAndSettle();
    expect(find.text('详情·v2'), findsOneWidget);

    await tester.ensureVisible(find.text('立即播放'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即播放'));
    await tester.pumpAndSettle();

    expect(router.stack.last.name, PlayerRoute.name);
    var     args = router.stack.last.routeData.argsAs<PlayerRouteArgs>();
    expect(args.id, 'v2');
    expect(args.ep, 1);
    expect(repo.detailCalls, contains('v2'));

    await tester.tap(find.byKey(PlayerKeys.back));
    await tester.pumpAndSettle();
    expect(find.text('详情·v2'), findsOneWidget);
    expect(find.text('详情·v1'), findsNothing);

    // 切回 v1：详情页 didUpdateWidget 重置选中集，播放回到 v1 第 1 集
    await tester.tap(find.text('卡片·v1'));
    await tester.pumpAndSettle();
    expect(find.text('详情·v1'), findsOneWidget);
    await tester.ensureVisible(find.text('立即播放'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即播放'));
    await tester.pumpAndSettle();

    args = router.stack.last.routeData.argsAs<PlayerRouteArgs>();
    expect(args.id, 'v1');
    expect(args.ep, 1);
  });
}

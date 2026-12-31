import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/detail/detail_page.dart';
import '../lib/src/features/player/player_auto_next.dart';
import '../lib/src/providers/auth_provider.dart';
import '../lib/src/providers/detail_providers.dart';
import '../lib/src/widgets/common.dart';

/// 测试用登录态：避免依赖安全存储 / 网络。
class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async =>
      const AuthState(user: null, loggedIn: false, revision: 0);
}

Widget _wrap(Widget child) => ProviderScope(
      overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
      child: TranslationProvider(
        child: MaterialApp(
          home: Scaffold(backgroundColor: Colors.black, body: child),
        ),
      ),
    );

class _DetailRoute extends PageRouteInfo<void> {
  const _DetailRoute() : super('DetailRoute');
  static PageInfo get page => PageInfo(
        'DetailRoute',
        builder: (_) => const DetailPage(id: 'd1'),
      );
}

class _FakePlayerRoute extends PageRouteInfo<void> {
  const _FakePlayerRoute() : super('FakePlayerRoute');
  static PageInfo get page => PageInfo(
        'FakePlayerRoute',
        builder: (_) => const _FakePlayerPage(ep: 3),
      );
}

/// 仅写回最新观看进度并等待返回，避免真实 media_kit 初始化。
class _FakePlayerPage extends StatefulWidget {
  const _FakePlayerPage({required this.ep});
  final int ep;

  @override
  State<_FakePlayerPage> createState() => _FakePlayerPageState();
}

class _FakePlayerPageState extends State<_FakePlayerPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cache = GetIt.I<CacheService>();
      await cache.saveEpisodeProgress('d1', widget.ep, 45000);
      await cache.saveProgress('d1', widget.ep, 45000);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('fake-player'),
              TextButton(
                onPressed: () => context.router.maybePop(),
                child: const Text('fake-back'),
              ),
            ],
          ),
        ),
      );
}

RootStackRouter _createRouter() => RootStackRouter.build(
      routes: [
        AutoRoute(path: '/detail/:id', page: _DetailRoute.page, initial: true),
        AutoRoute(path: '/play/:id/:ep', page: _FakePlayerRoute.page),
      ],
    );

VideoDetail _fakeDetail({int count = 4}) => VideoDetail(
      id: 'd1',
      title: '测试短剧',
      episodeCount: count,
      episodes: List<EpisodeItem>.generate(
        count,
        (i) => EpisodeItem(epNum: i + 1, status: 1),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    if (!GetIt.I.isRegistered<HgRuntimeConfig>()) {
      GetIt.I.registerSingleton<HgRuntimeConfig>(HgRuntimeConfig());
    }
  });

  group('自动连播倒计时', () {
    testWidgets('3 秒倒计时逐秒刷新并在到期后仅回调一次', (tester) async {
      final controller = AutoNextController(
        countdown: const Duration(milliseconds: 90),
      );
      addTearDown(controller.dispose);
      var fired = 0;
      final t = Translations();

      await tester.pumpWidget(
        _wrap(
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.active
                ? AutoNextCountdownBar(
                    t: Translations.of(context),
                    remaining: controller.remaining,
                    onPlayNow: () {},
                    onCancel: controller.cancel,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      );
      controller.start(() => fired++);
      await tester.pump();
      expect(find.byKey(AutoNextCountdownBar.bannerKey), findsOneWidget);
      expect(find.text(t.player.nextCountdown), findsOneWidget);
      expect(find.text('3 s'), findsOneWidget);
      expect(find.text(t.player.playNextNow), findsOneWidget);
      expect(find.text(t.player.cancelAutoNext), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 30));
      expect(find.text('2 s'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.text('1 s'), findsOneWidget);
      expect(fired, 0);
      await tester.pump(const Duration(milliseconds: 30));
      expect(fired, 1);
      expect(find.byKey(AutoNextCountdownBar.bannerKey), findsNothing);
      // 到期后不再重复触发
      await tester.pump(const Duration(milliseconds: 200));
      expect(fired, 1);
    });

    testWidgets('点击「取消连播」立即停表且不触发切集', (tester) async {
      final controller = AutoNextController(
        countdown: const Duration(milliseconds: 90),
      );
      addTearDown(controller.dispose);
      var fired = 0;

      await tester.pumpWidget(
        _wrap(
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.active
                ? AutoNextCountdownBar(
                    t: Translations.of(context),
                    remaining: controller.remaining,
                    onPlayNow: () {},
                    onCancel: controller.cancel,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      );
      controller.start(() => fired++);
      await tester.pump();
      await tester.tap(find.byKey(AutoNextCountdownBar.cancelKey));
      await tester.pump();
      expect(controller.active, isFalse);
      expect(find.byKey(AutoNextCountdownBar.bannerKey), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(fired, 0);
    });

    testWidgets('点击「立即播放」立即回调且取消倒计时', (tester) async {
      final controller = AutoNextController(
        countdown: const Duration(milliseconds: 300),
      );
      addTearDown(controller.dispose);
      var fired = 0;

      await tester.pumpWidget(
        _wrap(
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.active
                ? AutoNextCountdownBar(
                    t: Translations.of(context),
                    remaining: controller.remaining,
                    onPlayNow: () {
                      controller.cancel();
                      fired++;
                    },
                    onCancel: controller.cancel,
                  )
                : const SizedBox.shrink(),
          ),
        ),
      );
      controller.start(() => fired++);
      await tester.pump();
      await tester.tap(find.byKey(AutoNextCountdownBar.playNowKey));
      await tester.pump();
      expect(fired, 1);
      await tester.pump(const Duration(milliseconds: 400));
      expect(fired, 1);
    });
  });

  group('片尾引导', () {
    test('仅自动连播开启且存在下一集时进入倒计时', () {
      expect(
        decideCompletionOutcome(autoPlayNext: true, hasNext: true),
        CompletionOutcome.autoNext,
      );
      expect(
        decideCompletionOutcome(autoPlayNext: false, hasNext: true),
        CompletionOutcome.endGuidance,
      );
      expect(
        decideCompletionOutcome(autoPlayNext: true, hasNext: false),
        CompletionOutcome.endGuidance,
      );
      expect(
        decideCompletionOutcome(autoPlayNext: false, hasNext: false),
        CompletionOutcome.endGuidance,
      );
    });

    testWidgets('存在下一集时展示下一集快捷入口', (tester) async {
      final t = Translations();
      var next = 0;
      var replay = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: PlayerEndGuidanceBar(
              t: t,
              hasNext: true,
              onNext: () => next++,
              onReplay: () => replay++,
            ),
          ),
        ),
      );
      expect(find.byKey(PlayerEndGuidanceBar.guidanceKey), findsOneWidget);
      expect(find.text('${t.player.next} · ${t.player.playNextNow}'),
          findsOneWidget);
      await tester.tap(find.byKey(PlayerEndGuidanceBar.nextKey));
      await tester.pump();
      expect(next, 1);
      expect(replay, 0);
    });

    testWidgets('无下一集时展示重播入口', (tester) async {
      final t = Translations();
      var next = 0;
      var replay = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: PlayerEndGuidanceBar(
              t: t,
              hasNext: false,
              onNext: () => next++,
              onReplay: () => replay++,
            ),
          ),
        ),
      );
      expect(find.byKey(PlayerEndGuidanceBar.replayKey), findsOneWidget);
      expect(find.text(t.common.retry), findsOneWidget);
      await tester.tap(find.byKey(PlayerEndGuidanceBar.replayKey));
      await tester.pump();
      expect(replay, 1);
      expect(next, 0);
    });
  });

  group('详情页续播集同步', () {
    test('仅接受可播且未锁定的进度集', () {
      final episodes = [
        EpisodeItem(epNum: 1, status: 1),
        EpisodeItem(epNum: 2, status: 1),
        EpisodeItem(epNum: 3, status: 0),
      ];
      expect(
        resolveDetailResumeEpisode(
          const PlayProgress(ep: 2, positionMs: 1000),
          episodes,
          1,
        ),
        2,
      );
      expect(
        resolveDetailResumeEpisode(
          const PlayProgress(ep: 3, positionMs: 1000),
          episodes,
          1,
        ),
        1,
      );
      expect(resolveDetailResumeEpisode(null, episodes, 1), 1);
      expect(
        resolveDetailResumeEpisode(
          const PlayProgress(ep: 5, positionMs: 1000),
          const [],
          1,
        ),
        5,
      );
    });

    testWidgets('展示继续观看徽标，并从播放页返回后同步选中集', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final cache = CacheService(await SharedPreferences.getInstance());
      await cache.saveEpisodeProgress('d1', 2, 12000);
      await cache.saveProgress('d1', 2, 12000);
      if (!GetIt.I.isRegistered<CacheService>()) {
        GetIt.I.registerSingleton<CacheService>(cache);
      } else {
        GetIt.I.unregister<CacheService>();
        GetIt.I.registerSingleton<CacheService>(cache);
      }

      final router = _createRouter();
      final detail = _fakeDetail();
      final t = Translations();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_FakeAuthNotifier.new),
            videoDetailProvider.overrideWith((ref, id) async => detail),
            relatedVideosProvider.overrideWith(
              (ref, id) async => const <VideoCard>[],
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp.router(routerConfig: router.config()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DetailPage), findsOneWidget);

      // 上次观看第 2 集：徽标可见且第 2 集被选中
      expect(find.byKey(const Key('detail-continue-watching')), findsOneWidget);
      expect(find.text('${t.detail.continueWatching} · 2'), findsOneWidget);
      bool isSelected(int ep) => tester.widget<FilterPill>(
            find.ancestor(
              of: find.text('$ep'),
              matching: find.byType(FilterPill),
            ),
          ).selected;
      expect(isSelected(1), isFalse);
      expect(isSelected(2), isTrue);

      // 点击「立即播放」进入播放页，模拟播放器写回第 3 集进度后返回
      await tester.tap(find.text(t.detail.play));
      await tester.pumpAndSettle();
      expect(find.text('fake-player'), findsOneWidget);
      await tester.tap(find.text('fake-back'));
      await tester.pumpAndSettle();
      expect(find.byType(DetailPage), findsOneWidget);

      // 返回后自动同步到第 3 集，徽标也指向第 3 集
      expect(isSelected(3), isTrue);
      expect(isSelected(2), isFalse);
      expect(find.text('${t.detail.continueWatching} · 3'), findsOneWidget);
    });
  });
}

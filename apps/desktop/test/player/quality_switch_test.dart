import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../lib/src/features/player/player_controller.dart';
import '../../lib/src/features/player/player_keys.dart';
import '../../lib/src/features/player/player_page.dart';

class _QualityFakeRepo extends HuangguoRepository {
  _QualityFakeRepo(super.fallback, super.edge, super.config);

  @override
  Future<VideoDetail> detail(String id) async => VideoDetail(
        id: id,
        title: '清晰度测试作品',
        episodes: [
          EpisodeItem(epNum: 1, title: '第一集', status: 1, durationSec: 120),
          EpisodeItem(epNum: 2, title: '第二集', status: 1, durationSec: 130),
        ],
      );

  @override
  Future<PlaybackInfo> playback(String id, int ep) async =>
      PlaybackInfo(url: 'https://cdn.example.com/$id/$ep/master.m3u8');

  @override
  Future<Map<String, dynamic>> playbackViaWorker(String id, int ep) async =>
      {'url': 'https://cdn.example.com/$id/$ep/master.m3u8'};
}

class _QualityFakeController implements DesktopPlayerController {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _error = StreamController<String>.broadcast();

  final List<String> played = <String>[];
  double speed = 1.0;
  double volume = 1.0;

  @override
  bool get available => true;
  @override
  PlayerService? get nativeService => null;
  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<bool> get bufferingStream => _buffering.stream;
  @override
  Stream<bool> get completedStream => _completed.stream;
  @override
  Stream<String> get errorStream => _error.stream;

  @override
  Future<void> ensureInitialized() async {}
  @override
  Future<void> play(String url, {Duration? startAt}) async => played.add(url);
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double value) async => speed = value;
  @override
  Future<void> setVolume(double value) async => volume = value;
  @override
  Future<void> pause() async {}
  @override
  Future<void> playOrPause() async {}

  void dispose() {
    _position.close();
    _duration.close();
    _playing.close();
    _buffering.close();
    _completed.close();
    _error.close();
  }
}

Future<_QualityFakeRepo> _makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  return _QualityFakeRepo(fallback, edge, config);
}

const List<QualityVariant> _twoVariants = [
  QualityVariant(
    key: '720p',
    url: 'https://cdn.example.com/v1/1/high.m3u8',
    label: '720P',
    height: 720,
    bandwidth: 2400000,
  ),
  QualityVariant(
    key: '360p',
    url: 'https://cdn.example.com/v1/1/low.m3u8',
    label: '360P',
    height: 360,
    bandwidth: 800000,
  ),
];

Future<void> _pumpPlayer(
  WidgetTester tester, {
  required _QualityFakeRepo repo,
  required _QualityFakeController controller,
  required Future<List<QualityVariant>> Function(String rawUrl) loader,
}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PlayerPage(
          id: 'v1',
          ep: 1,
          controller: controller,
          repository: repo,
          qualityVariantLoader: loader,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async => await LocaleSettings.setLocale(AppLocale.zh));
  setUp(() async => await GetIt.I.reset());

  testWidgets('真实多流清单提供清晰度切换并保留倍速与音量', (tester) async {
    final repo = await _makeRepo();
    final controller = _QualityFakeController();
    addTearDown(controller.dispose);
    await _pumpPlayer(
      tester,
      repo: repo,
      controller: controller,
      loader: (_) async => _twoVariants,
    );

    expect(controller.played, [
      'https://cdn.example.com/v1/1/master.m3u8',
    ]);
    final menu = find.byKey(PlayerKeys.qualityMenu);
    expect(menu, findsOneWidget);
    expect(find.text('自动'), findsWidgets);

    // 先通过顶栏倍速菜单调整倍速，切换清晰度后应保持。
    await tester.tap(find.byKey(PlayerKeys.speedTop));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5x').last);
    await tester.pumpAndSettle();
    expect(controller.speed, 1.5);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.qualityOption('720p')), findsOneWidget);
    expect(find.byKey(PlayerKeys.qualityOption('360p')), findsOneWidget);

    await tester.tap(find.byKey(PlayerKeys.qualityOption('360p')));
    await tester.pumpAndSettle();

    expect(controller.played.last, 'https://cdn.example.com/v1/1/low.m3u8');
    expect(controller.speed, 1.5);
    expect(controller.volume, 1.0);
    expect(find.text('360P'), findsWidgets);

    // 切回自动档位重新播放 master 自适应清单。
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PlayerKeys.qualityOption(kAutoQualityKey)));
    await tester.pumpAndSettle();
    expect(
      controller.played.last,
      'https://cdn.example.com/v1/1/master.m3u8',
    );
  });

  testWidgets('单流清单不伪造可切换档位，仅展示自动', (tester) async {
    final repo = await _makeRepo();
    final controller = _QualityFakeController();
    addTearDown(controller.dispose);
    await _pumpPlayer(
      tester,
      repo: repo,
      controller: controller,
      loader: (_) async => const [],
    );

    expect(find.byKey(PlayerKeys.qualityMenu), findsOneWidget);
    expect(find.text('720P'), findsNothing);
    expect(find.text('自动'), findsWidgets);
    // 单流下点击「自动」标签不弹出任何档位菜单。
    await tester.tap(find.byKey(PlayerKeys.qualityMenu));
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.qualityOption('360p')), findsNothing);

    // 切集后依然保持单流语义，不出现伪造档位。
    await tester.tap(find.byKey(PlayerKeys.nextEpisode));
    await tester.pumpAndSettle();
    expect(find.text('720P'), findsNothing);
    expect(controller.played.last, contains('/v1/2/master.m3u8'));
  });
}

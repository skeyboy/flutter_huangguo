import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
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

class _ManyEpisodesRepo extends HuangguoRepository {
  _ManyEpisodesRepo(super.fallback, super.edge, super.config);

  final List<String> playbackCalls = <String>[];
  int episodeCount = 60;
  int lockedEp = 10;

  @override
  Future<VideoDetail> detail(String id) async => VideoDetail(
        id: id,
        title: '分屏选集测试',
        episodes: [
          for (var i = 1; i <= episodeCount; i++)
            EpisodeItem(
              epNum: i,
              title: '第 $i 集标题',
              status: i == lockedEp ? 0 : 1,
              durationSec: 120 + i,
            ),
        ],
      );

  @override
  Future<PlaybackInfo> playback(String id, int ep) async {
    playbackCalls.add('$id#$ep');
    return PlaybackInfo(url: 'https://cdn.example.com/$id/$ep.m3u8');
  }
}

Future<_ManyEpisodesRepo> _makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  return _ManyEpisodesRepo(fallback, edge, config);
}

class _RecordingController implements DesktopPlayerController {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _error = StreamController<String>.broadcast();

  final List<Duration> seeks = <Duration>[];
  final List<double> volumes = <double>[];
  final List<String> played = <String>[];
  int playOrPauseCount = 0;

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
  Future<void> seek(Duration position) async => seeks.add(position);
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);
  @override
  Future<void> pause() async {}
  @override
  Future<void> playOrPause() async => playOrPauseCount++;

  void emitPosition(Duration d) => _position.add(d);
  void emitDuration(Duration d) => _duration.add(d);

  void dispose() {
    _position.close();
    _duration.close();
    _playing.close();
    _buffering.close();
    _completed.close();
    _error.close();
  }
}

Future<void> _pumpPlayer(
  WidgetTester tester, {
  required _ManyEpisodesRepo repo,
  required _RecordingController controller,
  String id = 'v1',
  int ep = 1,
}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PlayerPage(
          id: id,
          ep: ep,
          controller: controller,
          repository: repo,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async => await GetIt.I.reset());

  testWidgets('右侧分屏抽屉滑出覆盖视频区右侧，不挤压视频与控制条', (tester) async {
    final repo = await _makeRepo()..episodeCount = 3;
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    final stageBefore = tester.getRect(find.byKey(PlayerKeys.videoStage));
    final fullscreenBefore = tester.getRect(find.byKey(PlayerKeys.fullscreen));

    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleTop));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final panel = tester.getRect(find.byKey(PlayerKeys.episodePanel));
    final stageAfter = tester.getRect(find.byKey(PlayerKeys.videoStage));
    expect(stageAfter, stageBefore);
    expect(tester.getRect(find.byKey(PlayerKeys.fullscreen)), fullscreenBefore);
    expect(panel.right, closeTo(stageAfter.right, 1));
    expect(panel.left, greaterThan(stageAfter.left));
    expect(panel.width, lessThan(stageAfter.width * 0.5));
    // 控制条未被抽屉遮挡
    expect(
      panel.bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(PlayerKeys.fullscreen)).top),
    );

    await tester.tap(find.byKey(PlayerKeys.episodePanelClose));
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodePanel), findsNothing);

    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleBottom));
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodePanel), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodePanel), findsNothing);
  });

  testWidgets('多集自动滚动定位当前集，支持搜索与分段范围筛选', (tester) async {
    final repo = await _makeRepo();
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller, ep: 40);
    expect(repo.playbackCalls, ['v1#40']);

    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleTop));
    await tester.pumpAndSettle();

    expect(find.byKey(PlayerKeys.episodeRangeMenu), findsOneWidget);
    // 当前集 40 自动滚动到可视区，第 1 集仍在列表上方未构建
    final scrollState = tester.stateList<ScrollableState>(
      find.descendant(
        of: find.byKey(PlayerKeys.episodePanel),
        matching: find.byType(Scrollable),
      ),
    ).last;
    expect(scrollState.position.pixels, greaterThan(0));
    expect(find.byKey(PlayerKeys.episodeTile(40)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(1)), findsNothing);

    await tester.enterText(find.byKey(PlayerKeys.episodeSearch), '45');
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodeTile(45)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(40)), findsNothing);

    await tester.tap(find.byKey(PlayerKeys.episodeTile(45)));
    await tester.pumpAndSettle();
    expect(repo.playbackCalls.last, 'v1#45');
    expect(controller.played.last, 'https://cdn.example.com/v1/45.m3u8');

    await tester.tap(find.byKey(PlayerKeys.episodeSearchClear));
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodeTile(40)), findsOneWidget);

    await tester.tap(find.byKey(PlayerKeys.episodeRangeMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('31-60').last);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodeTile(40)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(5)), findsNothing);
  });

  testWidgets('锁定集不可点且搜索框输入不触发播放器快捷键', (tester) async {
    final repo = await _makeRepo();
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleTop));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(PlayerKeys.episodeSearch), '10');
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodeTile(10)), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    await tester.tap(find.byKey(PlayerKeys.episodeTile(10)));
    await tester.pumpAndSettle();
    expect(repo.playbackCalls, ['v1#1']);

    await tester.enterText(find.byKey(PlayerKeys.episodeSearch), '  ');
    await tester.pumpAndSettle();
    expect(controller.playOrPauseCount, 0);
  });

  testWidgets('快捷键支持播放暂停、快进快退、切集、音量与面板开关', (tester) async {
    final repo = await _makeRepo()..episodeCount = 3;
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(controller.playOrPauseCount, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(controller.seeks, [
      const Duration(seconds: 10),
      Duration.zero,
    ]);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    expect(controller.volumes.last, 0.0);
    // 静音时按 ↑ 恢复静音前音量（1.0），按 ↓ 保持静音
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(controller.volumes.last, 0.0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(controller.volumes.last, closeTo(1.0, 0.001));

    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(controller.played.last, endsWith('/v1/2.m3u8'));
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expect(controller.played.last, endsWith('/v1/1.m3u8'));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftRight);
    await tester.pumpAndSettle();
    expect(controller.played.last, endsWith('/v1/2.m3u8'));

    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodePanel), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.episodePanel), findsNothing);
  });

  testWidgets('全屏下 Esc 先关闭抽屉再退出全屏', (tester) async {
    final repo = await _makeRepo()..episodeCount = 3;
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    await tester.tap(find.byKey(PlayerKeys.fullscreen));
    await tester.pumpAndSettle();
    expect(
      find.byKey(PlayerKeys.playPause, skipOffstage: false),
      findsNWidgets(2),
    );

    final toggles = find.byKey(
      PlayerKeys.episodePanelToggleTop,
      skipOffstage: false,
    );
    await tester.tap(toggles.last);
    await tester.pumpAndSettle();
    expect(
      find.byKey(PlayerKeys.episodePanel, skipOffstage: false),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      find.byKey(PlayerKeys.episodePanel, skipOffstage: false),
      findsNothing,
    );
    expect(
      find.byKey(PlayerKeys.playPause, skipOffstage: false),
      findsNWidgets(2),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
  });

  testWidgets('初始集定位与切集时重置进度并保留自动连播状态', (tester) async {
    final repo = await _makeRepo()..episodeCount = 3;
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller, ep: 2);
    expect(repo.playbackCalls, ['v1#2']);
    expect(find.text('分屏选集测试 · 第 2 集'), findsOneWidget);

    controller.emitDuration(const Duration(seconds: 200));
    controller.emitPosition(const Duration(seconds: 80));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(PlayerKeys.autoNext));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(PlayerKeys.nextEpisode));
    await tester.pumpAndSettle();
    expect(repo.playbackCalls.last, 'v1#3');
    expect(find.text('分屏选集测试 · 第 3 集'), findsOneWidget);
    expect(
      (tester.widget<Switch>(find.byKey(PlayerKeys.autoNext)).value),
      isFalse,
    );
    final slider = tester.widget<Slider>(find.byKey(PlayerKeys.seekSlider));
    expect(slider.value, 0);
  });

  testWidgets('选集标题显示可播集数，并为已看集添加轻量标记', (tester) async {
    final repo = await _makeRepo()
      ..episodeCount = 5
      ..lockedEp = 4;
    final prefs = await SharedPreferences.getInstance();
    final cache = CacheService(prefs);
    await cache.saveEpisodeProgress('v1', 2, 30000);
    GetIt.I.registerSingleton<CacheService>(cache);
    final controller = _RecordingController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller, ep: 1);
    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleTop));
    await tester.pumpAndSettle();

    expect(find.text('选集 · 全4集'), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeWatched(2)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeWatched(3)), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });
}

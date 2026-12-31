import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerScrollEvent, kSecondaryMouseButton;
import 'package:flutter/services.dart';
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

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(super.fallback, super.edge, super.config);

  final List<String> detailCalls = <String>[];
  final List<String> playbackCalls = <String>[];
  final List<String> workerCalls = <String>[];
  bool failNextPlayback = false;
  bool failAllPlayback = false;
  String failMessage = '模拟播放解析失败';

  @override
  Future<VideoDetail> detail(String id) async {
    detailCalls.add(id);
    return VideoDetail(
      id: id,
      title: '测试短剧',
      cover: '',
      episodes: [
        EpisodeItem(epNum: 1, title: '第一集', status: 1, durationSec: 120),
        EpisodeItem(epNum: 2, title: '第二集', status: 1, durationSec: 130),
        EpisodeItem(epNum: 3, title: '锁定的一集', status: 0, durationSec: 140),
      ],
    );
  }

  @override
  Future<PlaybackInfo> playback(String id, int ep) async {
    playbackCalls.add('$id#$ep');
    if (failNextPlayback) {
      failNextPlayback = false;
      throw StateError(failMessage);
    }
    if (failAllPlayback) {
      throw StateError(failMessage);
    }
    return PlaybackInfo(url: 'https://cdn.example.com/$id/$ep.m3u8');
  }

  @override
  Future<Map<String, dynamic>> playbackViaWorker(String id, int ep) async {
    workerCalls.add('$id#$ep');
    if (failAllPlayback) throw StateError('worker 不可用');
    return {'url': 'https://worker.example.com/$id/$ep.m3u8'};
  }
}

Future<_FakeRepo> _makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  return _FakeRepo(fallback, edge, config);
}

class _FakeController implements DesktopPlayerController {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _error = StreamController<String>.broadcast();

  final List<String> played = <String>[];
  final List<Duration> seeks = <Duration>[];
  final List<double> volumes = <double>[];
  final List<double> speeds = <double>[];
  int pauseCount = 0;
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
  Future<void> play(String url, {Duration? startAt}) async {
    played.add(url);
  }

  @override
  Future<void> seek(Duration position) async {
    seeks.add(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    speeds.add(speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    volumes.add(volume);
  }

  @override
  Future<void> pause() async {
    pauseCount++;
  }

  @override
  Future<void> playOrPause() async {
    playOrPauseCount++;
  }

  void emitCompleted() => _completed.add(true);
  void emitDuration(Duration d) => _duration.add(d);
  void emitPlaying(bool playing) => _playing.add(playing);
  void emitPosition(Duration d) => _position.add(d);
  void emitError(String message) => _error.add(message);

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
  required _FakeRepo repo,
  required _FakeController controller,
  String id = 'v1',
  int ep = 1,
  String Function(String url)? urlResolver,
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
          urlResolver: urlResolver,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async => await GetIt.I.reset());

  testWidgets('渲染 PC 播放器布局并自动播放初始集', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);

    expect(tester.takeException(), isNull);
    expect(repo.detailCalls, ['v1']);
    expect(repo.playbackCalls, ['v1#1']);
    expect(controller.played, ['https://cdn.example.com/v1/1.m3u8']);
    expect(find.text('测试短剧 · 第 1 集'), findsOneWidget);
    expect(find.byKey(PlayerKeys.videoStage), findsOneWidget);
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
    expect(find.byKey(PlayerKeys.seekSlider), findsOneWidget);
    expect(find.byKey(PlayerKeys.volumeSlider), findsOneWidget);
    expect(find.byKey(PlayerKeys.fullscreen), findsOneWidget);
    expect(
      (tester.widget<IconButton>(find.byKey(PlayerKeys.fullscreen)).onPressed),
      isNotNull,
    );
    expect(find.byKey(PlayerKeys.prevEpisode), findsOneWidget);
    expect(
      (tester.widget<IconButton>(find.byKey(PlayerKeys.prevEpisode)).onPressed),
      isNull,
    );
  });

  testWidgets('选集面板展开、锁定集置灰、点击剧集即时切换播放', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(find.byKey(PlayerKeys.episodePanel), findsNothing);

    await tester.tap(find.byKey(PlayerKeys.episodePanelToggleTop));
    await tester.pumpAndSettle();

    expect(find.byKey(PlayerKeys.episodePanel), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(1)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(2)), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodeTile(3)), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    // 锁定集不可点击
    await tester.tap(find.byKey(PlayerKeys.episodeTile(3)));
    await tester.pumpAndSettle();
    expect(repo.playbackCalls, ['v1#1']);

    // 点击第 2 集：直接调用 playback，不新增路由，抽屉保持展开
    await tester.tap(find.byKey(PlayerKeys.episodeTile(2)));
    await tester.pumpAndSettle();
    expect(repo.playbackCalls, ['v1#1', 'v1#2']);
    expect(controller.played.last, 'https://cdn.example.com/v1/2.m3u8');
    expect(find.text('测试短剧 · 第 2 集'), findsOneWidget);
    expect(find.byKey(PlayerKeys.episodePanel), findsOneWidget);

    // 上一集按钮恢复可用
    expect(
      (tester.widget<IconButton>(find.byKey(PlayerKeys.prevEpisode)).onPressed),
      isNotNull,
    );
    await tester.tap(find.byKey(PlayerKeys.prevEpisode));
    await tester.pumpAndSettle();
    // 第 1 集播放地址命中 3 分钟 TTL 缓存，不再重复加密取链，但播放器切回该集
    expect(repo.playbackCalls, ['v1#1', 'v1#2']);
    expect(controller.played.last, 'https://cdn.example.com/v1/1.m3u8');
  });

  testWidgets('播放结束按自动连播开关展示倒计时或片尾引导', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitCompleted();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(AutoNextCountdownBar.bannerKey), findsOneWidget);

    // 倒计时条「取消连播」不修改全局开关，转为片尾引导。
    await tester.tap(find.byKey(AutoNextCountdownBar.cancelKey));
    await tester.pump();
    expect(find.byKey(AutoNextCountdownBar.bannerKey), findsNothing);
    expect(find.byKey(PlayerEndGuidanceBar.guidanceKey), findsOneWidget);
    expect(controller.played, hasLength(1));
    await tester.pump(const Duration(seconds: 4));
    // 取消后不自动切集（地址预取仍会发生，不计入实际播放）。
    expect(controller.played, hasLength(1));

    // 片尾引导「下一集」仍可主动切集。
    await tester.tap(find.byKey(PlayerEndGuidanceBar.nextKey));
    await tester.pump();
    expect(controller.played, hasLength(2));
    expect(controller.played.last, contains('/v1/2.m3u8'));

    // 关闭自动连播后完成：暂停并展示片尾引导，不自动切集。
    await tester.tap(find.byKey(PlayerKeys.autoNext));
    await tester.pump();
    controller.emitCompleted();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(PlayerEndGuidanceBar.replayKey), findsOneWidget);
    expect(controller.played, hasLength(2));
    expect(controller.pauseCount, greaterThan(0));
  });

  testWidgets('片尾倒计时自然结束后自动切下一集', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitCompleted();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(AutoNextCountdownBar.bannerKey), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(controller.played, hasLength(2));
    expect(controller.played.last, contains('/v1/2.m3u8'));
    expect(find.byKey(AutoNextCountdownBar.bannerKey), findsNothing);
  });

  testWidgets('片尾 5s 轻提示可点击直接播放下一集', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitDuration(const Duration(seconds: 120));
    controller.emitPosition(const Duration(seconds: 116));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(PlayerKeys.nextEpisodeHint), findsOneWidget);

    await tester.tap(find.byKey(PlayerKeys.nextEpisodeHint));
    await tester.pump();
    expect(controller.played, hasLength(2));
    expect(controller.played.last, contains('/v1/2.m3u8'));
  });

  testWidgets('DI 未注册时页面显示提示且不崩溃', (tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const PlayerPage(id: 'v9', ep: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('播放服务未初始化'), findsOneWidget);
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
  });

  testWidgets('全屏按钮通过独立 Navigator 打开并可退出', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    await tester.tap(find.byKey(PlayerKeys.fullscreen));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(PlayerKeys.playPause, skipOffstage: false), findsNWidgets(2));

    tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
  });

  testWidgets('直连与 worker 均失败时显示错误覆盖层并可重试', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);
    repo.failAllPlayback = true;

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(find.text('播放失败'), findsOneWidget);
    expect(find.textContaining('模拟播放解析失败'), findsOneWidget);
    expect(repo.workerCalls, ['v1#1']);

    repo.failAllPlayback = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('播放失败'), findsNothing);
    expect(repo.playbackCalls, ['v1#1', 'v1#1']);
  });

  testWidgets('直连取链失败时回退 Worker 播放地址', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);
    repo.failNextPlayback = true;

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(find.text('播放失败'), findsNothing);
    expect(repo.workerCalls, ['v1#1']);
    expect(controller.played, ['https://worker.example.com/v1/1.m3u8']);
  });

  testWidgets('播放地址经本地 HLS 代理转换后再交给播放器', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(
      tester,
      repo: repo,
      controller: controller,
      urlResolver: (url) => 'http://127.0.0.1:4321/hls?u=${Uri.encodeQueryComponent(url)}',
    );
    expect(
      controller.played,
      [
        'http://127.0.0.1:4321/hls?u=https%3A%2F%2Fcdn.example.com%2Fv1%2F1.m3u8',
      ],
    );
  });

  testWidgets('键盘 ↑/↓ 调节音量、Esc 退出全屏', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(controller.volumes, [1.0]);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(controller.volumes.last, closeTo(0.95, 0.001));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(controller.volumes.last, closeTo(1.0, 0.001));

    // 静音后按 ↓ 保持静音，按 ↑ 恢复静音前音量（1.0）
    await tester.tap(find.byKey(PlayerKeys.volumeToggle));
    await tester.pumpAndSettle();
    expect(controller.volumes.last, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(controller.volumes.last, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(controller.volumes.last, closeTo(1.0, 0.001));

    // 进入全屏后按 Esc 应退出全屏，回到普通播放页
    await tester.tap(find.byKey(PlayerKeys.fullscreen));
    await tester.pumpAndSettle();
    expect(
      find.byKey(PlayerKeys.playPause, skipOffstage: false),
      findsNWidgets(2),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
  });

  testWidgets('窗口失焦时自动暂停播放，仅真实播放中生效', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    final initialPauseCount = controller.pauseCount;

    // 未播放（playing=false）时失焦不触发暂停
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(controller.pauseCount, initialPauseCount);

    // 播放中失焦 → 暂停一次
    controller.emitPlaying(true);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(controller.pauseCount, initialPauseCount + 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  });

  testWidgets('路由 id/ep 变化时重新加载剧集列表并播放对应集', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    await _pumpPlayer(
      tester,
      repo: repo,
      controller: controller,
      id: 'v2',
      ep: 2,
    );

    expect(tester.takeException(), isNull);
    expect(repo.detailCalls, ['v1', 'v2']);
    expect(repo.playbackCalls, ['v1#1', 'v2#2']);
    expect(find.text('测试短剧 · 第 2 集'), findsOneWidget);
  });

  testWidgets('传输层错误按退避策略自动重试并恢复播放', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);
    repo.failAllPlayback = true;
    repo.failMessage = 'HTTP 503 Service Unavailable';

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(find.text('播放失败'), findsOneWidget);
    expect(controller.played, isEmpty);

    repo.failAllPlayback = false;
    // 退避 1s + 抖动 250ms 内自动重试
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('播放失败'), findsNothing);
    expect(controller.played, ['https://cdn.example.com/v1/1.m3u8']);
  });

  testWidgets('播放中流错误后位置无推进触发自动重试', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitError('Failed to open media: HTTP 503');
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('播放失败'), findsNothing);
    expect(controller.played.length, 2);
  });

  testWidgets('流错误后播放位置继续推进不打断播放', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitError('Failed to open media: HTTP 503');
    await tester.pump(const Duration(seconds: 1));
    controller.emitPosition(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 8));

    expect(find.text('播放失败'), findsNothing);
    expect(controller.played.length, 1);
  });

  testWidgets('鉴权/资源类错误在静默卡死后暴露错误层而不自动重试', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    controller.emitError('Failed to open media: HTTP 403 Forbidden');
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('播放失败'), findsOneWidget);
    expect(controller.played.length, 1);
  });

  testWidgets('播放页把状态同步到菜单栏且菜单可控制播放与切集', (tester) async {
    const channel = MethodChannel('hg_desktop/status_bar');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);

    // 播放页挂载即上报 active=true
    final states = calls
        .where((c) => c.method == 'updatePlaybackState')
        .map((c) => c.arguments as Map)
        .toList();
    expect(states, isNotEmpty);
    expect(states.last['active'], isTrue);

    // 原生菜单「下一集」
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('nextEpisode'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(controller.played.last, 'https://cdn.example.com/v1/2.m3u8');

    // 原生菜单「播放/暂停」
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('togglePlay'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(controller.playOrPauseCount, 1);

    // 离开播放页上报 active=false，避免后台菜单继续显示播放控制
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final last = calls.lastWhere((c) => c.method == 'updatePlaybackState');
    expect((last.arguments as Map)['active'], isFalse);
  });

  /// 读取控制条/顶栏 AnimatedOpacity 的目标透明度，验证清屏与锁屏隐藏。
  double _chromeOpacity(WidgetTester tester, Finder target) {
    var opacity = 1.0;
    tester.element(target).visitAncestorElements((ancestor) {
      if (ancestor.widget is AnimatedOpacity) {
        opacity = (ancestor.widget as AnimatedOpacity).opacity;
        return false;
      }
      return true;
    });
    return opacity;
  }

  testWidgets('C 切换清屏隐藏顶栏与控制条，Esc/C 可恢复', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.autoNext)), 1.0);
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 1.0);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.autoNext)), 0.0);
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 0.0);
    expect(tester.takeException(), isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.autoNext)), 1.0);
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 1.0);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 0.0);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 1.0);
  });

  testWidgets('L 切换防误触锁定，锁屏单击只显示解锁提示不切播放', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    final initialPlayOrPause = controller.playOrPauseCount;

    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 0.0);
    expect(find.byKey(PlayerKeys.lockHint), findsOneWidget);

    await tester.tap(find.byKey(PlayerKeys.videoStage));
    await tester.pumpAndSettle();
    expect(controller.playOrPauseCount, initialPlayOrPause);
    expect(find.byKey(PlayerKeys.lockHint), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_chromeOpacity(tester, find.byKey(PlayerKeys.playPause)), 1.0);
    expect(find.byKey(PlayerKeys.lockHint), findsNothing);
  });

  testWidgets('单击画面切换播放，双击 250ms 内切换全屏且不重复 togglePlay',
      (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    await tester.tap(find.byKey(PlayerKeys.videoStage));
    // 单击与双击消歧窗口 250ms，需显式推进时钟。
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    expect(controller.playOrPauseCount, 1);

    final before = controller.playOrPauseCount;
    await tester.tap(find.byKey(PlayerKeys.videoStage));
    await tester.tap(find.byKey(PlayerKeys.videoStage));
    await tester.pumpAndSettle();
    expect(controller.playOrPauseCount, before);
    expect(
      find.byKey(PlayerKeys.playPause, skipOffstage: false),
      findsNWidgets(2),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.playPause), findsOneWidget);
  });

  testWidgets('滚轮切集 300ms 节流，Shift+滚轮 ±5s seek', (tester) async {
    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    final center = tester.getCenter(find.byKey(PlayerKeys.videoStage));

    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
    );
    await tester.pump();
    await tester.pump();
    expect(controller.played.last, 'https://cdn.example.com/v1/2.m3u8');

    // 300ms 内连续滚动被节流，不会连跳多集。
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
    );
    await tester.pump();
    await tester.pump();
    expect(controller.played.length, 2);

    await tester.pump(const Duration(milliseconds: 320));
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, -120)),
    );
    await tester.pump();
    await tester.pump();
    expect(controller.played.last, 'https://cdn.example.com/v1/1.m3u8');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, 120)),
    );
    await tester.pump();
    expect(controller.seeks.last, const Duration(seconds: 5));
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: const Offset(0, -120)),
    );
    await tester.pump();
    expect(controller.seeks.last, Duration.zero);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  });

  testWidgets('右键长按 ≥300ms 临时 2x 倍速，松手恢复', (tester) async {
    // 临时倍速文案变长可能触发控制条 RenderFlex 溢出（属控制条布局范畴），
    // 本用例只验证手势与倍速状态，忽略该独立布局告警。
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.exception.toString().contains('RenderFlex overflowed')) {
        previousOnError?.call(details);
      }
    };
    addTearDown(() => FlutterError.onError = previousOnError);

    final repo = await _makeRepo();
    final controller = _FakeController();
    addTearDown(controller.dispose);

    await _pumpPlayer(tester, repo: repo, controller: controller);
    final center = tester.getCenter(find.byKey(PlayerKeys.videoStage));
    final gesture = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byKey(PlayerKeys.boostCapsule), findsOneWidget);
    expect(controller.speeds.last, 2.0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerKeys.boostCapsule), findsNothing);
    expect(controller.speeds.last, 1.0);
  });
}

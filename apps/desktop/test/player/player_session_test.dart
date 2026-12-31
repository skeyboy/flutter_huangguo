import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_player/hg_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../lib/src/features/player/playback_url_resolver.dart';
import '../../lib/src/features/player/player_controller.dart';
import '../../lib/src/features/player/player_session.dart';

class _FakeController implements DesktopPlayerController {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _error = StreamController<String>.broadcast();

  final List<(String url, Duration? startAt)> plays = [];
  final List<Duration> seeks = [];
  final List<double> speeds = [];
  final List<double> volumes = [];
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
    plays.add((url, startAt));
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

  void emitPosition(Duration d) => _position.add(d);
  void emitDuration(Duration d) => _duration.add(d);
  void emitPlaying(bool p) => _playing.add(p);
  void emitBuffering(bool b) => _buffering.add(b);
  void emitCompleted() => _completed.add(true);
  void emitError(String message) => _error.add(message);

  Future<void> close() async {
    await Future.wait<void>([
      _position.close(),
      _duration.close(),
      _playing.close(),
      _buffering.close(),
      _completed.close(),
      _error.close(),
    ]);
  }
}

class _FakeHlsProxy extends HgHlsProxy {
  final List<String> prefetched = [];
  bool Function()? lastShouldContinue;

  @override
  Future<HlsPrefetchResult> prefetch(
    String originUrl, {
    int maxSegments = 2,
    int? maxVariants,
    int? maxPrefetchResources,
    int? maxPrefetchBytes,
    bool Function()? shouldContinue,
  }) async {
    prefetched.add(originUrl);
    lastShouldContinue = shouldContinue;
    return HlsPrefetchResult(
      manifestOk: true,
      attempted: 1,
      succeeded: 1,
      failedTargets: const [],
      aborted: false,
      bytesFetched: 0,
    );
  }
}

class _Env {
  _Env(this.cache, this.hlsProxy) {
    controller = _FakeController();
    urlResolver = PlaybackUrlResolver(
      loader: (id, ep) async {
        urlLoads.add('$id#$ep');
        return 'https://cdn.example.com/$id/$ep.m3u8';
      },
    );
    session = PlayerSession(
      controller: controller,
      repository: null,
      id: 'v1',
      ep: 1,
      playbackUrlResolver: urlResolver,
      cache: cache,
      hlsProxy: hlsProxy,
      now: () => clock,
    );
  }

  DateTime clock = DateTime(2026, 1, 1);
  final CacheService cache;
  final _FakeHlsProxy hlsProxy;
  late final _FakeController controller;
  late final PlaybackUrlResolver urlResolver;
  late final PlayerSession session;
  final List<String> urlLoads = [];

  bool _disposed = false;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    session.dispose();
    await controller.close();
  }
}

Future<_Env> _makeEnv() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return _Env(CacheService(prefs), _FakeHlsProxy());
}

void main() {
  setUp(() async => await GetIt.I.reset());

  testWidgets('首次进入按历史进度续播，近尾重置且页内重进从 0 起播',
      (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.cache.saveEpisodeProgress('v1', 1, 45000);

    await env.session.start();
    await tester.pump();
    expect(env.controller.plays.single, (
      'https://cdn.example.com/v1/1.m3u8',
      const Duration(seconds: 45),
    ));
    expect(env.session.position, const Duration(seconds: 45));
    expect(env.session.watchedEpisodes, contains(1));

    // duration 就绪后发现距片尾 <=3s：重置到 0 并落盘。
    env.controller.emitDuration(const Duration(seconds: 47));
    await tester.pump();
    expect(env.controller.seeks, [Duration.zero]);
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      Duration.zero,
    );

    // 页内先切 2 集，再切回 1 集：非首次进入，尊重用户选择从 0 起播。
    await env.session.playEpisode(2);
    await tester.pump();
    await env.session.playEpisode(1);
    await tester.pump();
    expect(env.controller.plays.last.$2, isNull);
  });

  testWidgets('切集、拖动与 dispose 立即落盘，播放中 2s 节流与单调合并',
      (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();
    env.controller.emitDuration(const Duration(seconds: 120));
    env.controller.emitPlaying(true);

    env.controller.emitPosition(const Duration(seconds: 10));
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 10),
    );

    // 2s 内的后续位置更新被节流。
    env.controller.emitPosition(const Duration(seconds: 12));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 10),
    );

    env.clock = env.clock.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    env.controller.emitPosition(const Duration(seconds: 14));
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 14),
    );

    // 用户拖动立即落盘；大幅回拖触发 reset 覆盖单调高水位。
    env.session.seek(const Duration(seconds: 40));
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 40),
    );
    env.session.seek(const Duration(seconds: 5));
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 5),
    );

    // 切集前落盘，切集后播放中进度在 dispose 时立即落盘。
    env.session.seek(const Duration(seconds: 30));
    await tester.pump();
    await env.session.playEpisode(2);
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      const Duration(seconds: 30),
    );
    env.controller.emitDuration(const Duration(seconds: 120));
    env.controller.emitPlaying(true);
    env.controller.emitPosition(const Duration(seconds: 22));
    await tester.pump();
    await env.dispose();
    await tester.pump();
    expect(
      (await env.cache.detailedProgressOf('v1', 2)!).position,
      const Duration(seconds: 22),
    );
  });

  testWidgets('临时 2× 倍速与静音音量步进语义', (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();

    env.session.setSpeed(1.5);
    expect(env.session.effectiveSpeed, 1.5);
    env.session.setBoost(true);
    expect(env.session.tempBoost, isTrue);
    expect(env.session.effectiveSpeed, 2.0);
    expect(env.controller.speeds.last, 2.0);
    expect(env.session.speed, 1.5);

    env.session.setBoost(false);
    expect(env.session.effectiveSpeed, 1.5);
    expect(env.controller.speeds.last, 1.5);

    env.session.setVolume(0.8);
    env.session.toggleMute();
    expect(env.session.muted, isTrue);
    expect(env.controller.volumes.last, 0);
    env.session.adjustVolume(-0.05);
    expect(env.session.muted, isTrue);
    expect(env.controller.volumes.last, 0);
    env.session.adjustVolume(0.05);
    expect(env.session.muted, isFalse);
    expect(env.controller.volumes.last, closeTo(0.8, 0.001));
  });

  testWidgets('控制层 3s 自动隐藏及暂停/拖动/缓冲/面板/锁定/清屏约束',
      (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();
    env.controller.emitPlaying(true);
    await tester.pump();
    expect(env.session.controlsVisible, isTrue);

    await tester.pump(const Duration(seconds: 3));
    expect(env.session.controlsVisible, isFalse);

    env.session.showControls();
    await tester.pump(const Duration(seconds: 2));
    expect(env.session.controlsVisible, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(env.session.controlsVisible, isFalse);

    // 暂停不自动隐藏。
    env.controller.emitPlaying(false);
    await tester.pump();
    expect(env.session.controlsVisible, isTrue);
    await tester.pump(const Duration(seconds: 5));
    expect(env.session.controlsVisible, isTrue);

    // 恢复播放后重新计时；拖动、缓冲、面板、临时倍速、锁定期间不隐藏。
    env.controller.emitPlaying(true);
    await tester.pump();
    env.session.beginScrub();
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.controlsVisible, isTrue);
    env.session.endScrub();
    await tester.pump(const Duration(seconds: 3));
    expect(env.session.controlsVisible, isFalse);

    env.controller.emitBuffering(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.controlsVisible, isTrue);
    env.controller.emitBuffering(false);
    await tester.pump(const Duration(seconds: 3));
    expect(env.session.controlsVisible, isFalse);

    env.session.openPanel();
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.controlsVisible, isTrue);
    env.session.closePanel();
    await tester.pump(const Duration(seconds: 3));
    expect(env.session.controlsVisible, isFalse);

    env.session.setBoost(true);
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.controlsVisible, isTrue);
    env.session.setBoost(false);
    await tester.pump(const Duration(seconds: 3));
    expect(env.session.controlsVisible, isFalse);

    env.session.setLocked(true);
    expect(env.session.locked, isTrue);
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.controlsVisible, isTrue);
    // 锁定态屏蔽切集、快捷键与拖动，但 Esc 解锁由 setLocked/toggleLocked 处理。
    env.session.playNext();
    env.session.seekBy(const Duration(seconds: 10));
    env.session.togglePlay();
    await tester.pump();
    expect(env.session.ep, 1);
    expect(env.controller.seeks, isEmpty);
    expect(env.controller.playOrPauseCount, 0);
    env.session.toggleLocked();
    expect(env.session.locked, isFalse);

    // 清屏隐藏控制层与浮层，恢复后显示控制层。
    env.session.openPanel();
    env.session.toggleCleanScreen();
    expect(env.session.cleanScreen, isTrue);
    expect(env.session.controlsVisible, isFalse);
    expect(env.session.panelOpen, isFalse);
    env.session.toggleCleanScreen();
    expect(env.session.cleanScreen, isFalse);
    expect(env.session.controlsVisible, isTrue);
  });

  testWidgets('起播后预取下一集地址，片尾 5s 再触发地址与 HLS 媒体预取',
      (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();
    expect(env.urlLoads, ['v1#1']);

    // 起播成功后延迟预取下一集地址。
    await tester.pump(const Duration(milliseconds: 1600));
    expect(env.urlLoads, ['v1#1', 'v1#2']);
    expect(env.hlsProxy.prefetched, isEmpty);

    env.controller.emitDuration(const Duration(seconds: 120));
    env.controller.emitPosition(const Duration(seconds: 116));
    await tester.pump();
    expect(env.session.nextEpisodeHint, isTrue);
    expect(
      env.hlsProxy.prefetched,
      ['https://cdn.example.com/v1/2.m3u8'],
    );

    // shouldContinue 在切集后返回 false，可中止进行中的预取。
    final shouldContinue = env.hlsProxy.lastShouldContinue;
    expect(shouldContinue, isNotNull);
    expect(shouldContinue!(), isTrue);
    await env.session.playEpisode(2);
    await tester.pump();
    expect(shouldContinue(), isFalse);
  });

  testWidgets('首帧信号与同剧切集旧帧保持 10s 兜底复位', (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();
    expect(env.session.firstFrameReady, isFalse);
    expect(env.session.holdPreviousFrame, isFalse);

    env.session.onFirstFrame();
    expect(env.session.firstFrameReady, isTrue);

    await env.session.playEpisode(2);
    await tester.pump();
    expect(env.session.holdPreviousFrame, isTrue);
    expect(env.session.firstFrameReady, isFalse);
    env.session.onFirstFrame();
    expect(env.session.holdPreviousFrame, isFalse);
    expect(env.session.firstFrameReady, isTrue);

    await env.session.playEpisode(3);
    await tester.pump();
    expect(env.session.holdPreviousFrame, isTrue);
    await tester.pump(const Duration(seconds: 10));
    expect(env.session.holdPreviousFrame, isFalse);
  });

  testWidgets('自动连播关闭时暂停并显示控制层，播完按近尾重置进度',
      (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();
    env.controller.emitDuration(const Duration(seconds: 120));
    env.controller.emitPlaying(true);
    await tester.pump();

    env.session.setAutoNext(false);
    env.controller.emitCompleted();
    await tester.pump();
    expect(env.controller.pauseCount, greaterThan(0));
    expect(env.session.controlsVisible, isTrue);
    expect(
      (await env.cache.detailedProgressOf('v1', 1)!).position,
      Duration.zero,
    );

    expect(env.session.endGuidanceVisible, isTrue);
    expect(env.session.endGuidanceHasNext, isTrue);

    // 自动连播开启时进入红果式 3s 倒计时，倒计时结束才切下一集。
    env.session.setAutoNext(true);
    env.controller.emitCompleted();
    await tester.pump();
    expect(env.session.autoNextActive, isTrue);
    expect(env.session.autoNextRemaining, 3);
    expect(env.session.endGuidanceVisible, isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(env.session.ep, 2);
    expect(env.session.autoNextActive, isFalse);
  });

  testWidgets('片尾倒计时支持取消转引导与立即播放', (tester) async {
    final env = await _makeEnv();
    addTearDown(env.dispose);
    await env.session.start();
    await tester.pump();

    // 取消本轮连播：不修改自动连播偏好，转入片尾引导。
    env.controller.emitCompleted();
    await tester.pump();
    expect(env.session.autoNextActive, isTrue);
    env.session.cancelAutoNext();
    await tester.pump();
    expect(env.session.autoNextActive, isFalse);
    expect(env.session.autoNext, isTrue);
    expect(env.session.endGuidanceVisible, isTrue);
    await tester.pump(const Duration(seconds: 4));
    expect(env.session.ep, 1);

    // 片尾引导点击下一集立即切集。
    env.session.endGuidanceNext();
    await tester.pump();
    expect(env.session.ep, 2);

    // 倒计时期间点击立即播放：跳过剩余等待，直接切下一集。
    env.session.setAutoNext(true);
    env.controller.emitCompleted();
    await tester.pump();
    expect(env.session.autoNextActive, isTrue);
    env.session.playNextNow();
    await tester.pump();
    expect(env.session.ep, 3);
    expect(env.session.autoNextActive, isFalse);
  });
}

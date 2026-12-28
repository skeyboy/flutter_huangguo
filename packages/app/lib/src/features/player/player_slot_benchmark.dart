import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'player_slot_bench_stats.dart';
import 'player_slot_probe.dart';

const _benchChannel = MethodChannel('hg_player_bench');

/// 读取原生启动参数：`adb shell am start ... --ez player_bench true --es scenario dual`。
/// 仅在 debug / profile 构建生效，release 包不会进入基准页面。
Future<PlayerSlotBenchConfig?> readPlayerSlotBenchConfig() async {
  if (!kDebugMode && !kProfileMode) return null;
  try {
    final map = await _benchChannel.invokeMapMethod<String, Object?>(
      'getConfig',
    );
    if (map == null || map['enabled'] != true) return null;
    return PlayerSlotBenchConfig.fromMap(map);
  } catch (_) {
    return null;
  }
}

class PlayerSlotBenchConfig {
  const PlayerSlotBenchConfig({
    required this.scenario,
    required this.rounds,
    required this.tag,
  });

  /// `single`（单实例 open 基线）或 `dual`（双实例预热切槽位）。
  final String scenario;
  final int rounds;
  final String tag;

  bool get isDual => scenario == 'dual';

  factory PlayerSlotBenchConfig.fromMap(Map<String, Object?> map) {
    final rounds = (map['rounds'] as num?)?.toInt() ?? 6;
    return PlayerSlotBenchConfig(
      scenario: (map['scenario'] as String?) == 'dual' ? 'dual' : 'single',
      rounds: rounds.clamp(1, 20),
      tag: (map['tag'] as String?) ?? 'run',
    );
  }
}

/// 基准壳：独立 MaterialApp，不加载正常业务路由，避免首页网络/动画干扰测量。
class PlayerSlotBenchApp extends StatelessWidget {
  const PlayerSlotBenchApp({super.key, required this.config});

  final PlayerSlotBenchConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark),
      home: PlayerSlotBenchScreen(config: config),
    );
  }
}

enum _BarState { idle, switching, ready }

const _barColors = {
  _BarState.idle: Color(0xFFFFFFFF),
  _BarState.switching: Color(0xFFFF0000),
  _BarState.ready: Color(0xFF00FF00),
};

class _BenchEpisode {
  const _BenchEpisode({
    required this.dramaId,
    required this.title,
    required this.episode,
    required this.url,
  });

  final String dramaId;
  final String title;
  final int episode;
  final String url;
}

class PlayerSlotBenchScreen extends StatefulWidget {
  const PlayerSlotBenchScreen({super.key, required this.config});

  final PlayerSlotBenchConfig config;

  @override
  State<PlayerSlotBenchScreen> createState() => _PlayerSlotBenchScreenState();
}

class _PlayerSlotBenchScreenState extends State<PlayerSlotBenchScreen> {
  static const double _barHeight = 96;

  final Stopwatch _clock = Stopwatch()..start();
  final List<BenchSample> _samples = [];

  late final BenchSlot _slotA;
  BenchSlot? _slotB;
  int _activeIdx = 0;
  _BarState _bar = _BarState.idle;
  String _status = 'boot';

  bool get _dual => widget.config.isDual;
  String get _tag => widget.config.tag;

  @override
  void initState() {
    super.initState();
    _slotA = BenchSlot(name: _dual ? 'D0' : 'S');
    if (_dual) _slotB = BenchSlot(name: 'D1');
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    unawaited(_slotA.dispose());
    final b = _slotB;
    if (b != null) unawaited(b.dispose());
    super.dispose();
  }

  void _log(String event, [Map<String, Object?> fields = const {}]) {
    final payload = <String, Object?>{
      'tag': _tag,
      'wallMs': DateTime.now().millisecondsSinceEpoch,
      ...fields,
    };
    debugPrint('[HG BENCH] $event ${jsonEncode(payload)}');
  }

  Future<void> _run() async {
    try {
      await _benchChannel.invokeMethod('keepScreenOn', {'enabled': true});
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } catch (_) {}
    _log('boot', {
      'scenario': _dual ? 'dual' : 'single',
      'rounds': widget.config.rounds,
    });
    try {
      final need = widget.config.rounds + 1;
      final episodes = await _resolveEpisodes(need);
      if (episodes.length < need) {
        _log('fatal', {
          'reason': 'not_enough_episodes',
          'resolved': episodes.length,
          'need': need,
        });
        return;
      }
      _log('episodes_resolved', {
        'drama': episodes.first.dramaId,
        'title': episodes.first.title,
        'count': episodes.length,
        'firstUrlHost': Uri.tryParse(episodes.first.url)?.host ?? '',
      });
      await _warmUp(episodes.first);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      _log('state', {'value': 'ready_for_record'});
      // 留出 adb screenrecord 启动与稳定时间
      await Future<void>.delayed(const Duration(seconds: 5));
      _log('state', {'value': 'trials_begin'});
      for (var i = 0; i < widget.config.rounds; i++) {
        if (!mounted) return;
        if (_dual) {
          await _runDualTrial(i, episodes[i], episodes[i + 1]);
        } else {
          await _runSingleTrial(i, episodes[i], episodes[i + 1]);
        }
      }
      _emitSummary();
      _log('state', {'value': 'done', 'samples': _samples.length});
    } catch (e, st) {
      _log('fatal', {'error': e.toString()});
      debugPrint('$st');
    }
    try {
      await _benchChannel.invokeMethod('keepScreenOn', {'enabled': false});
    } catch (_) {}
  }

  Future<List<_BenchEpisode>> _resolveEpisodes(int need) async {
    final repo = GetIt.I<HuangguoRepository>();
    final paged = await repo.feed(1);
    final withEnough = paged.items
        .where((v) => v.id.isNotEmpty && (v.episodeCount ?? 0) >= need)
        .take(6)
        .toList();
    final candidates = withEnough.isNotEmpty
        ? withEnough
        : paged.items.where((v) => v.id.isNotEmpty).take(6).toList();
    for (final card in candidates) {
      final out = <_BenchEpisode>[];
      for (var ep = 1; ep <= need; ep++) {
        try {
          final info = await repo.playback(card.id, ep);
          if (info.url.isEmpty || !info.url.startsWith('http')) break;
          out.add(
            _BenchEpisode(
              dramaId: card.id,
              title: card.title,
              episode: ep,
              url: info.url,
            ),
          );
        } catch (e) {
          _log('resolve_ep_failed', {
            'drama': card.id,
            'ep': ep,
            'err': e.toString(),
          });
          break;
        }
      }
      if (out.length >= need) return out;
    }
    return const [];
  }

  Future<void> _warmUp(_BenchEpisode ep) async {
    final res = await _slotA.openFresh(ep.url);
    _log('warmup', {
      'slot': _slotA.name,
      'ep': ep.episode,
      ..._resFields(res),
    });
    await _settlePlayback(_slotA);
  }

  /// 等待播放位置真实推进，确保切换前处于稳定播放态。
  Future<void> _settlePlayback(
    BenchSlot slot, {
    Duration minAdvance = const Duration(milliseconds: 800),
  }) async {
    final start = slot.player.state.position;
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      final state = slot.player.state;
      if (state.playing && state.position - start >= minAdvance) return;
    }
    _log('settle_timeout', {
      'slot': slot.name,
      'posMs': slot.player.state.position.inMilliseconds,
      'playing': slot.player.state.playing,
    });
  }

  Future<void> _nextFrame() {
    final c = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!c.isCompleted) c.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    return c.future;
  }

  Future<void> _paintIdle() async {
    if (_bar != _BarState.idle && mounted) {
      setState(() => _bar = _BarState.idle);
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  void _setBar(_BarState value) {
    if (!mounted) return;
    setState(() {
      _bar = value;
      _status = value.name;
    });
  }

  Map<String, Object?> _resFields(BenchProbeResult r) => {
        'readyMs': r.readyMs,
        'detector': r.detector,
        if (r.openDoneMs != null) 'openDoneMs': r.openDoneMs,
        if (r.paramsMs != null) 'paramsMs': r.paramsMs,
        if (r.rectMs != null) 'rectMs': r.rectMs,
        if (r.positionMs != null) 'positionMs': r.positionMs,
        if (r.bufferingDoneMs != null) 'bufferingDoneMs': r.bufferingDoneMs,
        if (r.playingMs != null) 'playingMs': r.playingMs,
        if (r.timedOut) 'timedOut': true,
        if (r.errorCount > 0) 'errorCount': r.errorCount,
      };

  Future<void> _runSingleTrial(
    int trial,
    _BenchEpisode from,
    _BenchEpisode to,
  ) async {
    final slot = _slotA;
    await _settlePlayback(slot);
    await _paintIdle();
    final arm = slot.arm();
    final t0Wall = DateTime.now().millisecondsSinceEpoch;
    _setBar(_BarState.switching);
    _log('trial_begin', {
      'scenario': 'single',
      'trial': trial,
      'fromEp': from.episode,
      'toEp': to.episode,
      'baselinePosMs': slot.player.state.position.inMilliseconds,
      't0WallMs': t0Wall,
    });
    final future = arm.future;
    final opening = slot.player.open(Media(to.url), play: true);
    unawaited(
      opening.then((_) => arm.markOpenDone()).catchError((Object e) {
        _log('open_error', {'trial': trial, 'err': e.toString()});
      }),
    );
    BenchProbeResult res;
    try {
      res = await future.timeout(
        const Duration(milliseconds: 8500),
        onTimeout: () {
          arm.timeout();
          return BenchProbeResult(
            readyMs: 8500,
            detector: 'timeout',
            timedOut: true,
          );
        },
      );
    } catch (e) {
      res = BenchProbeResult(readyMs: 8500, detector: 'error', timedOut: true);
    }
    if (!mounted) return;
    _setBar(_BarState.ready);
    final sample = BenchSample(
      scenario: 'single',
      trial: trial,
      episode: to.episode,
      readyMs: res.readyMs,
      openDoneMs: res.openDoneMs,
      paramsMs: res.paramsMs,
      rectMs: res.rectMs,
      positionMs: res.positionMs,
      bufferingDoneMs: res.bufferingDoneMs,
      playingMs: res.playingMs,
      timedOut: res.timedOut,
      fallbackUsed: res.fallbackUsed,
      errorCount: res.errorCount,
      detector: res.detector,
    );
    _samples.add(sample);
    _log('trial_result', sample.toJson());
    await Future<void>.delayed(const Duration(milliseconds: 750));
    await _paintIdle();
  }

  Future<void> _runDualTrial(
    int trial,
    _BenchEpisode from,
    _BenchEpisode to,
  ) async {
    final active = _activeIdx == 0 ? _slotA : _slotB!;
    final standby = _activeIdx == 0 ? _slotB! : _slotA;

    // 1) 备槽位在后台静音预热下一集：open -> 首帧就绪 -> 暂停保留当前帧
    final preload = await standby.preload(to.url);
    final preloadPosMs = standby.player.state.position.inMilliseconds;
    _log('preload_result', {
      'trial': trial,
      'slot': standby.name,
      'ep': to.episode,
      'posMs': preloadPosMs,
      ..._resFields(preload),
    });

    // 2) 等待当前槽位稳定播放，画白条作为切换前基准
    await _settlePlayback(active);
    await _paintIdle();
    if (!mounted) return;

    // 3) 触发切换：同一帧内切换可见槽位并画红条
    final standbyPosBefore = standby.player.state.position;
    final t0Us = _clock.elapsedMicroseconds;
    final t0Wall = DateTime.now().millisecondsSinceEpoch;
    final nextActive = _activeIdx == 0 ? 1 : 0;
    _setBarAndActive(_BarState.switching, nextActive);
    _log('trial_begin', {
      'scenario': 'dual',
      'trial': trial,
      'fromEp': from.episode,
      'toEp': to.episode,
      'toSlot': standby.name,
      'standbyPosMs': standbyPosBefore.inMilliseconds,
      't0WallMs': t0Wall,
    });
    unawaited(
      standby.player.play().catchError((Object e) {
        _log('resume_error', {'trial': trial, 'err': e.toString()});
      }),
    );

    // 4) 槽位切换后的第一帧即为新画面（若纹理保留旧帧则无黑场）
    await _nextFrame();
    final visibleMs = (_clock.elapsedMicroseconds - t0Us) / 1000.0;

    // 5) 播放位置恢复推进（从暂停帧继续走）
    double? resumeMs;
    final deadline = DateTime.now().add(const Duration(seconds: 2));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      final pos = standby.player.state.position;
      if (pos - standbyPosBefore >= const Duration(milliseconds: 200)) {
        resumeMs = (_clock.elapsedMicroseconds - t0Us) / 1000.0;
        break;
      }
    }
    if (!mounted) return;
    _setBar(_BarState.ready);
    final sample = BenchSample(
      scenario: 'dual',
      trial: trial,
      episode: to.episode,
      readyMs: visibleMs,
      playingMs: resumeMs,
      preloadMs: preload.readyMs,
      timedOut: preload.timedOut || resumeMs == null,
      fallbackUsed: preload.fallbackUsed,
      errorCount: preload.errorCount,
      detector: preload.detector,
    );
    _samples.add(sample);
    _log('trial_result', {
      ...sample.toJson(),
      if (resumeMs != null) 'resumeMs': resumeMs,
      'visibleMs': visibleMs,
    });
    await Future<void>.delayed(const Duration(milliseconds: 750));
    await _paintIdle();
  }

  void _setBarAndActive(_BarState bar, int activeIdx) {
    if (!mounted) return;
    setState(() {
      _bar = bar;
      _activeIdx = activeIdx;
      _status = bar.name;
    });
  }

  void _emitSummary() {
    for (final scenario in const ['single', 'dual']) {
      final list = _samples.where((s) => s.scenario == scenario).toList();
      if (list.isEmpty) continue;
      final ready = BenchSummary.fromMs(list.map((s) => s.readyMs));
      final preloadValues = list.map((s) => s.preloadMs).whereType<double>();
      final preload = BenchSummary.fromMs(preloadValues);
      final resumeValues = list
          .where((s) => s.scenario == 'dual' && s.playingMs != null)
          .map((s) => s.playingMs!);
      final resume = BenchSummary.fromMs(resumeValues);
      _log('summary', {
        'scenario': scenario,
        'ready': ready.toJson(),
        'timeouts': list.where((s) => s.timedOut).length,
        'fallback': list.where((s) => s.fallbackUsed).length,
        if (preload.count > 0) 'preload': preload.toJson(),
        if (resume.count > 0) 'resume': resume.toJson(),
      });
    }
  }

  Widget _buildVideo(BenchSlot slot, {required bool visible}) {
    final video = Video(
      controller: slot.controller,
      fit: BoxFit.cover,
      fill: const Color(0xFF000000),
      controls: NoVideoControls,
    );
    return Positioned.fill(
      child: Opacity(
        opacity: visible ? 1 : 0,
        child: IgnorePointer(ignoring: !visible, child: video),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Column(
        children: [
          SizedBox(
            height: _barHeight,
            width: double.infinity,
            child: ColoredBox(color: _barColors[_bar]!),
          ),
          Expanded(
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_dual) ...[
                    _buildVideo(_slotA, visible: _activeIdx == 0),
                    _buildVideo(_slotB!, visible: _activeIdx == 1),
                  ] else
                    _buildVideo(_slotA, visible: true),
                  Positioned(
                    left: 12,
                    bottom: 8,
                    child: IgnorePointer(
                      child: Text(
                        'HG BENCH ${widget.config.scenario} ${widget.config.tag} '
                        '$_status n=${_samples.length}',
                        style: const TextStyle(
                          color: Color(0x80FFFFFF),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        // 防止基准页面在极小窗口下溢出
        mainAxisSize: MainAxisSize.max,
      ),
    );
  }
}

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// 单次 `arm` 的采集结果（毫秒均相对本次 arm 起点）。
class BenchProbeResult {
  BenchProbeResult({
    required this.readyMs,
    required this.detector,
    this.openDoneMs,
    this.paramsMs,
    this.rectMs,
    this.positionMs,
    this.bufferingDoneMs,
    this.playingMs,
    this.timedOut = false,
    this.errorCount = 0,
  });

  final double readyMs;

  /// `signals`（组合信号命中）/ `grace`（宽高比宽限）/ `fallback`（兜底）/ `timeout`。
  final String detector;
  final double? openDoneMs;
  final double? paramsMs;
  final double? rectMs;
  final double? positionMs;
  final double? bufferingDoneMs;
  final double? playingMs;
  final bool timedOut;
  final int errorCount;

  bool get fallbackUsed => detector != 'signals';
}

/// 对单个 Player + VideoController 的「open -> 首帧可显示」探测，
/// 判定条件与 `HgVideoView` 的首帧确认逻辑保持一致：
/// 真实视频参数 + 有效原生 rect + 宽高比一致 + 起播/缓冲结束信号。
class BenchSlot {
  BenchSlot({required this.name})
      : player = Player(
          configuration: const PlayerConfiguration(
            title: 'HG Bench',
            osc: false,
          ),
        ) {
    controller = VideoController(player);
    _bind();
  }

  final String name;
  final Player player;
  late final VideoController controller;

  final Stopwatch _clock = Stopwatch()..start();
  int get nowUs => _clock.elapsedMicroseconds;

  _Armed? _armed;
  _Armed? _preparedArm;

  void _bind() {
    controller.rect.addListener(_onRect);
    player.stream.videoParams.listen(_onParams);
    player.stream.position.listen(_onPosition);
    player.stream.buffering.listen(_onBuffering);
    player.stream.playing.listen(_onPlaying);
    player.stream.error.listen((e) {
      final a = _armed;
      if (a != null) {
        a.errorCount++;
        debugPrint('[HG BENCH] slot=${a.slot} error=${e.toString()}');
      }
    });
  }

  void _onRect() {
    final a = _armed;
    if (a == null || a.ready) return;
    final rect = controller.rect.value;
    if (rect == null || rect.width <= 1 || rect.height <= 1) return;
    if (a.rectMs == null) a.rectMs = _sinceArm(a);
    _evaluate(a);
  }

  void _onParams(VideoParams p) {
    final a = _armed;
    if (a == null || a.ready) return;
    final w = p.dw ?? p.w;
    final h = p.dh ?? p.h;
    if (w == null || h == null || w <= 0 || h <= 0) return;
    if (a.paramsMs == null) {
      a.paramsMs = _sinceArm(a);
      a.aspect = w / h;
    }
    _evaluate(a);
  }

  void _onPosition(Duration pos) {
    final a = _armed;
    if (a == null || a.ready) return;
    // 已播放中的实例：新集从 0 起播，位置需小于布防时的旧片位置；
    // 闲置/预热实例基线接近 0：接受任意正位置。
    final fresh = a.baselinePosition <= const Duration(seconds: 1);
    final acceptable =
        pos > Duration.zero && (fresh || pos < a.baselinePosition);
    if (acceptable) {
      if (a.positionMs == null) {
        a.positionMs = _sinceArm(a);
        _evaluate(a);
      }
    }
  }

  void _onBuffering(bool buffering) {
    final a = _armed;
    if (a == null || a.ready) return;
    if (buffering) {
      a.sawBuffering = true;
    } else if (a.sawBuffering) {
      if (a.bufferingDoneMs == null) {
        a.bufferingDoneMs = _sinceArm(a);
        _evaluate(a);
      }
    }
  }

  void _onPlaying(bool playing) {
    final a = _armed;
    if (a == null || a.ready) return;
    if (playing && a.playingMs == null) {
      a.playingMs = _sinceArm(a);
      _evaluate(a);
    }
  }

  /// 相对本次 arm 起点的毫秒偏移。
  double _sinceArm(_Armed a) =>
      (_clock.elapsedMicroseconds - a.armUs) / 1000.0;

  static bool _matchesAspect(Rect? rect, double? aspect) {
    if (rect == null || rect.width <= 1 || rect.height <= 1) return false;
    if (aspect == null || aspect <= 0) return false;
    final rectAspect = rect.width / rect.height;
    final tolerance = aspect * 0.08;
    return (rectAspect - aspect).abs() <= tolerance;
  }

  /// 布防下一次 `open`：记录基线位置并等待首帧信号。
  BenchArm arm() {
    _armed?.cancel();
    final a = _Armed(
      slot: name,
      baselinePosition: player.state.position,
      armedRect: controller.rect.value,
      armUs: _clock.elapsedMicroseconds,
    );
    _armed = a;
    // 兜底：与 HgVideoView 一致 2s 后若仍无完整信号则判就绪
    a.fallbackTimer = Timer(const Duration(seconds: 2), () {
      if (!a.ready && !a.completer.isCompleted) {
        _complete(a, 'fallback');
      }
    });
    // 若 VideoController 已持有当前尺寸且新片参数到达前 rect 不会变，
    // 仍可由 params + position 组合命中。
    _evaluate(a);
    return BenchArm._(this, a);
  }

  void _evaluate(_Armed a) {
    if (a.ready || a.completer.isCompleted) return;
    final rect = controller.rect.value;
    final surfaceReady = rect != null && rect.width > 1 && rect.height > 1;
    final paramsReady = a.paramsMs != null;
    final aspectOk = _matchesAspect(rect, a.aspect);
    if (!paramsReady || !surfaceReady) return;
    if (!aspectOk) {
      a.graceTimer ??= Timer(const Duration(milliseconds: 1200), () {
        if (!a.ready && !a.completer.isCompleted) {
          _complete(a, 'grace');
        }
      });
      return;
    }
    final strong = a.positionMs != null || a.bufferingDoneMs != null;
    final weak = a.rectMs != null || a.playingMs != null;
    if (!strong && !weak) return;
    if (a.confirmTimer != null) return;
    final delay = strong
        ? const Duration(milliseconds: 40)
        : const Duration(milliseconds: 220);
    a.confirmTimer = Timer(delay, () {
      if (!a.ready && !a.completer.isCompleted) {
        _complete(a, 'signals');
      }
    });
  }

  void _complete(_Armed a, String detector) {
    if (a.completer.isCompleted) return;
    a.ready = true;
    a.detector = detector;
    a.cancelTimers();
    _armed = null;
    a.completer.complete(
      BenchProbeResult(
        readyMs: _sinceArm(a),
        detector: detector,
        openDoneMs: a.openDoneMs,
        paramsMs: a.paramsMs,
        rectMs: a.rectMs,
        positionMs: a.positionMs,
        bufferingDoneMs: a.bufferingDoneMs,
        playingMs: a.playingMs,
        errorCount: a.errorCount,
      ),
    );
  }

  /// 预热备槽位：静音打开并在首帧就绪后暂停，保留当前帧在纹理里。
  Future<BenchProbeResult> preload(String url, {Duration timeout = const Duration(seconds: 8)}) async {
    final armHandle = arm();
    final future = armHandle.future;
    unawaited(
      () async {
        try {
          await player.setVolume(0);
          final opening = player.open(Media(url), play: true);
          unawaited(opening.then((_) => armHandle.markOpenDone()));
        } catch (e) {
          debugPrint('[HG BENCH] slot=$name preload_open_error=$e');
        }
      }(),
    );
    final result = await future.timeout(
      timeout,
      onTimeout: () {
        armHandle.timeout();
        return BenchProbeResult(
          readyMs: timeout.inMilliseconds.toDouble(),
          detector: 'timeout',
          timedOut: true,
        );
      },
    );
    // 等到确实开始出帧暂停，避免暂停过早仍停在黑场；再静音保持暂停态
    try {
      await player.pause();
      await player.setVolume(100);
    } catch (_) {}
    return result;
  }

  /// 单实例 open：与线上 PlayerService.play 相同的直连 open 调用。
  Future<BenchProbeResult> openFresh(
    String url, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final armHandle = arm();
    final future = armHandle.future;
    unawaited(
      player
          .open(Media(url), play: true)
          .then((_) => armHandle.markOpenDone())
          .catchError((Object e) {
        debugPrint('[HG BENCH] slot=$name open_error=$e');
      }),
    );
    return future.timeout(
      timeout,
      onTimeout: () {
        armHandle.timeout();
        return BenchProbeResult(
          readyMs: timeout.inMilliseconds.toDouble(),
          detector: 'timeout',
          timedOut: true,
        );
      },
    );
  }

  Future<void> dispose() async {
    _armed?.cancel();
    _preparedArm?.cancel();
    await player.dispose();
  }
}

/// `arm()` 返回句柄：用于标记 `open()` Future 完成并读取结果。
class BenchArm {
  BenchArm._(this._slot, this._armed);

  final BenchSlot _slot;
  final _Armed _armed;

  Future<BenchProbeResult> get future => _armed.completer.future;

  void markOpenDone() {
    if (_armed.openDoneMs == null) {
      _armed.openDoneMs = _slot._sinceArm(_armed);
    }
  }

  void timeout() {
    _armed.ready = true;
    _armed.cancelTimers();
    if (identical(_slot._armed, _armed)) _slot._armed = null;
  }
}

class _Armed {
  _Armed({
    required this.slot,
    required this.baselinePosition,
    required this.armedRect,
    required this.armUs,
  });

  final String slot;
  final Duration baselinePosition;
  final Rect? armedRect;
  final int armUs;
  final Completer<BenchProbeResult> completer = Completer<BenchProbeResult>();
  bool ready = false;
  String detector = '';
  int errorCount = 0;
  bool sawBuffering = false;
  double? aspect;
  double? openDoneMs;
  double? paramsMs;
  double? rectMs;
  double? positionMs;
  double? bufferingDoneMs;
  double? playingMs;
  Timer? fallbackTimer;
  Timer? confirmTimer;
  Timer? graceTimer;

  void cancelTimers() {
    fallbackTimer?.cancel();
    confirmTimer?.cancel();
    graceTimer?.cancel();
    fallbackTimer = null;
    confirmTimer = null;
    graceTimer = null;
  }

  void cancel() {
    cancelTimers();
    if (!completer.isCompleted) {
      completer.completeError(StateError('probe superseded'));
    }
  }
}

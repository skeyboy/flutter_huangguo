import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'player_service.dart';
import 'video_fit.dart';

/// 视频画面控件（media_kit_video）。
///
/// 首帧与防变形策略：
/// - [Video] 的 `aspectRatio` 始终来自真实 `videoParams`（解复用器返回的
///   width/height），不再透传 null 依赖可能短暂错误的原生 `rect` 宽度；
///   也不会写死 16/9 之类的猜测值，避免「先被拉伸再恢复」。
/// - 像素宽高比与旋转元数据由 [resolveVideoDisplaySize] 统一处理：优先
///   `dw/dh`，`rotate` 为 90°/270° 时交换宽高（与原生 surface `rect` 一致），
///   避免带旋转元数据的竖拍视频被按未旋转比例拉伸/误判首帧。
/// - 填充方式默认不写死：调用方不传 [fit] 时，由 [resolveVideoFit] 结合真实
///   展示比例、当前容器尺寸与 [landscape] 自动判定，以不裁切真实画面为优先。
/// - 首帧确认同时要求：已拿到视频参数、原生 surface `rect` 有效且宽高比与
///   真实参数一致（允许少量取整误差）、以及位置推进/缓冲结束/rect 变化等
///   渲染信号；任一条件不足时保持未就绪。
/// - 未就绪时画面保持隐藏：传了 [poster]（如 [VideoPoster] 视频自身关键帧）
///   时由海报覆盖并在首帧到达后平滑淡出；未传 [poster] 时 [Video] 以透明填充 +
///   `Opacity(0)` 挂载，让下层页面纯黑/垫底透出，既不会黑屏闪烁，也不会出现
///   用错误 rect 提前露出的变形帧。
class HgVideoView extends StatefulWidget {
  const HgVideoView({
    super.key,
    required this.service,
    this.aspectRatio,
    this.fit,
    this.landscape = false,
    this.poster,
    this.mediaKey,
    this.holdPreviousFrame = false,
    this.onFirstFrame,
  });

  final PlayerService service;

  /// 仅在需要主动覆盖原生画面比例时才传入；通常为 null，内部使用真实参数比例。
  final double? aspectRatio;

  /// 显式指定填充方式；为 null（默认）时按视频真实展示比例、容器比例与
  /// [landscape] 自动判定（见 [resolveVideoFit]），优先不裁切真实画面。
  final BoxFit? fit;

  /// 自动判定填充方式时，当前是否处于横屏沉浸播放布局。
  /// 仅影响「比例一致且横视频 + 横容器」时是否用 `BoxFit.cover` 铺满。
  final bool landscape;

  /// 首帧真正出画面前显示的 poster（建议传 [VideoPoster]，使用视频自身
  /// poster/关键帧，不要传剧集封面）；首帧确认后通过 `_posterOpacity` 淡出。
  final Widget? poster;

  /// 新媒体标识（如播放代数），变化时重新等待首帧并立刻恢复隐藏/封面。
  final Object? mediaKey;

  /// 同剧切集交接：保留上一集最后一帧，不盖封面、不隐藏 Texture，
  /// 直到新集首帧信号到达；由外层超时控制恢复封面兜底。
  final bool holdPreviousFrame;

  /// 当前媒体的真实首帧渲染完成回调。
  final VoidCallback? onFirstFrame;

  @override
  State<HgVideoView> createState() => _HgVideoViewState();
}

class _HgVideoViewState extends State<HgVideoView>
    with SingleTickerProviderStateMixin {
  late final VideoController _controller;

  /// value = 1 表示封面完全遮挡；reverse 时平滑淡出（duration 0 用于立刻恢复封面）。
  late final AnimationController _posterOpacity;

  PlatformVideoController? _platform;
  VoidCallback? _rectListener;
  StreamSubscription<int>? _generationSub;
  StreamSubscription<dynamic>? _videoParamsSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<bool>? _bufferingSub;
  Timer? _fallbackTimer;
  Timer? _confirmTimer;
  Timer? _aspectGraceTimer;
  Timer? _paramsFallbackTimer;

  int _generation = 0;
  int _seenPlayGeneration = 0;

  /// 本次布防是否已观察到新媒体 open；未 open 前（如切页预热）不得撤封面露出旧帧。
  bool _openObserved = false;
  Duration _armedPosition = Duration.zero;

  /// 同剧交接中：旧帧保持可见，等待新集首帧信号。
  bool _holdingPreviousFrame = false;

  /// 新媒体 open 已发起但尚未收到 videoParams 流事件。
  bool _awaitingParams = false;
  Rect? _armedRect;
  bool _frameReady = false;
  bool _paramsReady = false;

  /// 当前媒体真实展示尺寸（[resolveVideoDisplaySize]：dw/dh 优先、w/h 兜底，
  /// 已应用旋转元数据）；未知时为 null，不猜测比例。
  Size? _videoSize;

  /// 真实展示宽高比，未知时为 null；随 [_videoSize] 一起更新。
  double? get _videoAspectRatio => _videoSize?.aspectRatio;
  bool _rectAspectOk = false;
  bool _rectChanged = false;
  bool _nativeFirstFrame = false;
  bool _positionAdvanced = false;
  bool _bufferingAfterParams = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoController(widget.service.player);
    _posterOpacity = AnimationController(
      vsync: this,
      value: 1,
      duration: Duration.zero,
      reverseDuration: const Duration(milliseconds: 160),
    );
    _controller.notifier.addListener(_onPlatformChanged);
    _onPlatformChanged();
    // 只订阅一次：在自身回调里取消/重建订阅会漏掉紧随其后的 open 事件。
    _seenPlayGeneration = widget.service.playGeneration;
    _generationSub = widget.service.playGenerationStream.listen((gen) {
      _seenPlayGeneration = gen;
      _armGeneration(openObserved: true);
    });
    _armGeneration();
  }

  @override
  void didUpdateWidget(covariant HgVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mediaKey != oldWidget.mediaKey) {
      if (widget.holdPreviousFrame && _holdingPreviousFrame) {
        // 同剧交接期纹理 item 迁移（GlobalKey 复用同一 State）或连续快速切集：
        // 保留旧帧姿态但递增代数并重建订阅，既不清掉已确认的画面，也防止
        // 上一集的参数/位置/缓冲事件把新集误判为首帧已到。
        _armGeneration(preserveHold: true);
      } else {
        _armGeneration();
      }
    } else if (oldWidget.holdPreviousFrame &&
        !widget.holdPreviousFrame &&
        _holdingPreviousFrame) {
      // 同剧交接超时：恢复封面布防，避免旧帧无限停留
      _armGeneration();
    }
  }

  void _onPlatformChanged() {
    final previous = _platform;
    if (_rectListener != null && previous != null) {
      previous.rect.removeListener(_rectListener!);
      _rectListener = null;
    }
    _platform = _controller.notifier.value;
    final platform = _platform;
    if (platform == null) return;

    void onRect() {
      final rect = platform.rect.value;
      if (rect == null || rect.width <= 1 || rect.height <= 1) return;
      _rectAspectOk = _matchesAspect(rect, _videoAspectRatio);
      if (_armedRect != null && rect == _armedRect && !_rectChanged) {
        // 仍是布防时旧媒体的 rect：等新 surface 尺寸刷新
        return;
      }
      _rectChanged = true;
      _checkFirstFrame(_generation);
    }

    platform.rect.addListener(onRect);
    _rectListener = onRect;

    // media_kit 提供的原生「首帧已渲染」信号（首次有效，后续切集靠下面的组合信号）。
    unawaited(
      _controller.waitUntilFirstFrameRendered
          .then((_) {
            if (!mounted) return;
            _nativeFirstFrame = true;
            _checkFirstFrame(_generation);
          })
          .catchError((Object _) {}),
    );
    _checkFirstFrame(_generation);
  }

  /// 判断 rect 宽高比与真实视频参数是否一致（容忍取整/像素对齐误差）。
  static bool _matchesAspect(Rect? rect, double? aspect) {
    if (rect == null || rect.width <= 1 || rect.height <= 1) return false;
    if (aspect == null || aspect <= 0) return false;
    final rectAspect = rect.width / rect.height;
    final tolerance = aspect * 0.08;
    return (rectAspect - aspect).abs() <= tolerance;
  }

  /// 当前媒体（一次 open）重新布防：立刻恢复隐藏/封面，等待真实首帧。
  ///
  /// [preserveHold] 为 true 时（交接期再次切集）在代数递进与订阅重建后仍保留
  /// 旧帧保持态，避免连续切集时先闪封面。
  void _armGeneration({
    bool openObserved = false,
    bool preserveHold = false,
  }) {
    final gen = ++_generation;
    // mediaKey 变化会再次布防，但已观察到的 open 不应被清零，否则缓存命中/
    // 续播场景会卡在封面等待 2 秒甚至更久。
    if (openObserved) _openObserved = true;
    final wasReady = _frameReady;
    final holdFrame =
        (preserveHold || widget.holdPreviousFrame) && wasReady && gen > 1;
    _holdingPreviousFrame = holdFrame;
    _frameReady = holdFrame;
    _paramsReady = false;
    // 同剧交接保留旧帧时沿用旧媒体的展示尺寸（旧帧仍可见，避免比例/fit 跳变）；
    // 其余情况清空，等新媒体的 videoParams 到达再确定，避免沿用上一集参数。
    if (!holdFrame) _videoSize = null;
    _rectAspectOk = false;
    _rectChanged = false;
    _nativeFirstFrame = false;
    _positionAdvanced = false;
    _bufferingAfterParams = false;
    _awaitingParams = true;
    _armedRect = _platform?.rect.value;
    _armedPosition = widget.service.player.state.position;

    // 首次挂载且没有待处理的新 open 时，可直接采用当前 state 参数；
    // 否则必须等新媒体的 videoParams，避免沿用上一集参数提前撤封面。
    if (gen == 1 && widget.service.playGeneration == _seenPlayGeneration) {
      _adoptCurrentParams();
    }

    _fallbackTimer?.cancel();
    _confirmTimer?.cancel();
    _aspectGraceTimer?.cancel();
    _aspectGraceTimer = null;
    _paramsFallbackTimer?.cancel();
    _videoParamsSub?.cancel();
    _positionSub?.cancel();
    _bufferingSub?.cancel();

    if (mounted && !holdFrame && !_posterOpacity.isCompleted) {
      _posterOpacity.forward();
    }

    final player = widget.service.player;
    _videoParamsSub = player.stream.videoParams.listen((p) {
      final size = resolveVideoDisplaySize(
        width: p.w,
        height: p.h,
        displayWidth: p.dw,
        displayHeight: p.dh,
        rotationDegrees: p.rotate,
      );
      if (size != null) {
        _awaitingParams = false;
        _paramsReady = true;
        _videoSize = size;
        _rectAspectOk = _matchesAspect(_platform?.rect.value, size.aspectRatio);
        _checkFirstFrame(gen);
      }
    });
    _positionSub = player.stream.position.listen((pos) {
      if (pos > Duration.zero) {
        _positionAdvanced = true;
        _checkFirstFrame(gen);
      }
    });
    _bufferingSub = player.stream.buffering.listen((buffering) {
      if (!buffering && _paramsReady) {
        _bufferingAfterParams = true;
        _checkFirstFrame(gen);
      }
    });

    // 已缓冲/同 URL 重开时 libmpv 可能不重发 videoParams：短暂宽限后
    // 读取当前 state（position 已推进说明确实在当前媒体播放），
    // 避免回滑到已缓冲视频时封面长时间停留。
    _paramsFallbackTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted || gen != _generation || _frameReady || !_awaitingParams) {
        return;
      }
      if (widget.service.playGeneration != _seenPlayGeneration) return;
      // 位置推进，或已确认新 open 且时长可读（续播回退到比上一集更小的
      // 位置时后者才成立），才采用当前参数，避免误用上一集参数/旧帧。
      final advanced = player.state.position > _armedPosition;
      final decodable =
          _openObserved && player.state.duration > Duration.zero;
      if (!advanced && !decodable) return;
      _adoptCurrentParams();
      _checkFirstFrame(gen);
    });

    // 兜底：极少数媒体（如无视频轨或原生回调缺失/比例始终不匹配）不能一直停留在封面。
    _fallbackTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || gen != _generation || _frameReady) return;
      // 尚未发起新 open（如非激活 Tab 仅切页预热）时保持封面，不露出上一集的旧帧
      if (gen > 1 && !_openObserved) {
        return;
      }
      _scheduleFirstFrameConfirm(gen, Duration.zero);
    });

    // 媒体切换时若之前已出过画面，需要重建一次把 Video 立即隐藏，避免旧帧残留。
    // 同剧交接故意保留旧帧，不做隐藏重建。
    if (wasReady && mounted && !holdFrame) {
      final phase = SchedulerBinding.instance.schedulerPhase;
      if (phase == SchedulerPhase.idle) {
        setState(() {});
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() {});
        });
      }
    }

    _checkFirstFrame(gen);
  }

  /// 采用播放器当前 state 的视频参数与位置（首挂载 / 缓冲复用场景）。
  void _adoptCurrentParams() {
    final player = widget.service.player;
    final params = player.state.videoParams;
    final size = resolveVideoDisplaySize(
      width: params.w,
      height: params.h,
      displayWidth: params.dw,
      displayHeight: params.dh,
      rotationDegrees: params.rotate,
    );
    if (size != null) {
      _awaitingParams = false;
      _paramsReady = true;
      _videoSize = size;
      _rectAspectOk = _matchesAspect(_platform?.rect.value, size.aspectRatio);
      if (player.state.position > Duration.zero) {
        _positionAdvanced = true;
      }
    }
  }

  void _checkFirstFrame(int gen) {
    if (gen != _generation || !mounted) return;
    if (_holdingPreviousFrame) {
      // 同剧交接：旧帧持续可见，新媒体参数就绪且出现起播/缓冲/尺寸刷新信号即无缝接管
      if (_paramsReady &&
          (_positionAdvanced || _bufferingAfterParams || _rectChanged)) {
        _holdingPreviousFrame = false;
        widget.onFirstFrame?.call();
      }
      return;
    }
    if (_frameReady) return;
    final rect = _platform?.rect.value;
    final surfaceReady = rect != null && rect.width > 1 && rect.height > 1;
    // 参数与 surface 已就绪但 rect 比例与真实参数不一致（例如旋转元数据、
    // 个别平台的延迟/取整）：给出短暂宽限，超时后仍按真实参数比例显示，
    // 避免极少数设备永远停在封面/透明态。
    if (_paramsReady && surfaceReady && !_rectAspectOk) {
      _aspectGraceTimer ??= Timer(const Duration(milliseconds: 1200), () {
        if (!mounted || gen != _generation || _frameReady || !_paramsReady) {
          return;
        }
        final current = _platform?.rect.value;
        if (current == null || current.width <= 1 || current.height <= 1) {
          return;
        }
        _scheduleFirstFrameConfirm(gen, Duration.zero);
      });
      return;
    }
    // 真实参数 + 有效 surface + 宽高比与参数一致，三者齐备才可能撤封面
    if (!_paramsReady || !surfaceReady || !_rectAspectOk) return;

    // 仅有视频参数 + 原生输出 surface 就绪还不够：参数先于首帧到达。
    // 强信号（位置推进 / 缓冲结束）短延迟后撤封面；
    // 弱信号（surface 尺寸刷新 / 原生首帧通知）留足原生渲染时间再撤封面。
    if (_positionAdvanced || _bufferingAfterParams) {
      _scheduleFirstFrameConfirm(gen, const Duration(milliseconds: 40));
    } else if (_nativeFirstFrame || _rectChanged) {
      _scheduleFirstFrameConfirm(gen, const Duration(milliseconds: 220));
    }
  }

  void _scheduleFirstFrameConfirm(int gen, Duration delay) {
    if (gen != _generation || _frameReady) return;
    _confirmTimer?.cancel();
    _confirmTimer = Timer(delay, () {
      if (!mounted || gen != _generation || _frameReady) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || gen != _generation || _frameReady) return;
        _fallbackTimer?.cancel();
        setState(() => _frameReady = true);
        if (widget.poster != null) _posterOpacity.reverse();
        widget.onFirstFrame?.call();
      });
    });
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _confirmTimer?.cancel();
    _aspectGraceTimer?.cancel();
    _paramsFallbackTimer?.cancel();
    _aspectGraceTimer = null;
    _generationSub?.cancel();
    _videoParamsSub?.cancel();
    _positionSub?.cancel();
    _bufferingSub?.cancel();
    _controller.notifier.removeListener(_onPlatformChanged);
    if (_rectListener != null) {
      _platform?.rect.removeListener(_rectListener!);
    }
    _posterOpacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final poster = widget.poster;
    // 容器尺寸取本控件实际拿到的布局约束（而非屏幕尺寸），外层可能是全屏
    // Stack/PageView 项，也可能是受限容器；填充方式按「视频真实展示尺寸 ×
    // 容器尺寸 × 横竖屏」共同判定。
    return LayoutBuilder(
      builder: (context, constraints) {
        final fit =
            widget.fit ??
            resolveVideoFit(
              videoSize: _videoSize,
              containerSize: constraints.biggest,
              isLandscape: widget.landscape,
            );
        final video = Video(
          controller: _controller,
          fit: fit,
          // 用真实参数比例约束渲染盒子，rect 短暂异常也不会把画面拉伸
          aspectRatio: widget.aspectRatio ?? _videoAspectRatio,
          // 透明底：未出首帧时不铺黑，露出下层页面封面
          fill: Colors.transparent,
          // 关闭 media_kit 内置控制层，避免播放/快进按钮常驻遮挡画面；
          // 控制交互统一由外层页面自行绘制。
          controls: NoVideoControls,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            if (poster != null)
              video
            else
              // 未确认首帧前完全隐藏 Texture，避免错误 rect 的帧闪现
              IgnorePointer(
                child: Opacity(opacity: _frameReady ? 1 : 0, child: video),
              ),
            if (poster != null)
              AnimatedBuilder(
                animation: _posterOpacity,
                builder: (context, child) => IgnorePointer(
                  child: Opacity(opacity: _posterOpacity.value, child: child),
                ),
                child: poster,
              ),
          ],
        );
      },
    );
  }
}

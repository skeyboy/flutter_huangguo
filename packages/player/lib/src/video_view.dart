import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'player_service.dart';

/// 视频画面控件（media_kit_video）。
///
/// - [aspectRatio] 默认留空，直接使用 media_kit 原生输出的 `rect` 宽高比：
///   传入猜测值（例如竖剧固定 16/9）会把原生 Texture 拉伸/压扁到错误比例，
///   直到视频参数返回后才恢复正常，造成「先变形再恢复」。
/// - 提供 [poster] 时会在真实首帧渲染完成前叠加在最上层，遮住 [Video] 的
///   黑色 `fill` 和尚未出画面的 Texture，避免切集/起播黑屏闪烁。
class HgVideoView extends StatefulWidget {
  const HgVideoView({
    super.key,
    required this.service,
    this.aspectRatio,
    this.fit = BoxFit.contain,
    this.poster,
    this.mediaKey,
    this.onFirstFrame,
  });

  final PlayerService service;

  /// 仅在需要主动覆盖原生画面比例时才传入；通常为 null。
  final double? aspectRatio;
  final BoxFit fit;

  /// 首帧真正出画面前显示的封面（一般与页面垫底封面相同）。
  final Widget? poster;

  /// 新媒体标识（如 [PlayerService.playGeneration]），变化时重新等待首帧并立刻恢复封面。
  final Object? mediaKey;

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

  int _generation = 0;
  int _armedPlayGeneration = 0;
  Rect? _armedRect;
  bool _frameReady = false;
  bool _paramsReady = false;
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
    // 直接订阅 PlayerService，确保 open() 前就重新布防，不漏掉新媒体的 videoParams
    _generationSub = widget.service.playGenerationStream.listen((_) {
      _armGeneration();
    });
    _armGeneration();
  }

  @override
  void didUpdateWidget(covariant HgVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mediaKey != oldWidget.mediaKey) {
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
      if (_armedRect != null && rect == _armedRect) return;
      _rectChanged = true;
      _checkFirstFrame(_generation);
    }

    platform.rect.addListener(onRect);
    _rectListener = onRect;

    // media_kit 提供的原生「首帧已渲染」信号（首次有效，后续切集靠下面的组合信号）。
    unawaited(
      _controller.waitUntilFirstFrameRendered.then((_) {
        if (!mounted) return;
        _nativeFirstFrame = true;
        _checkFirstFrame(_generation);
      }).catchError((Object _) {}),
    );
    _checkFirstFrame(_generation);
  }

  /// 当前媒体（一次 open）重新布防：立刻恢复封面，等待真实首帧。
  void _armGeneration() {
    final gen = ++_generation;
    _frameReady = false;
    _paramsReady = false;
    _rectChanged = false;
    _nativeFirstFrame = false;
    _positionAdvanced = false;
    _bufferingAfterParams = false;
    _armedRect = _platform?.rect.value;
    _armedPlayGeneration = widget.service.playGeneration;

    // 首次挂载时若已有媒体在播（state 中已有参数），可直接参与首帧判定；
    // 后续切集必须等新 open 通过 videoParams 流推送参数，避免沿用旧媒体参数提前撤封面。
    if (gen == 1) {
      final params = widget.service.player.state.videoParams;
      final w = params.dw ?? params.w;
      final h = params.dh ?? params.h;
      if (w != null && h != null && w > 0 && h > 0) _paramsReady = true;
    }

    _fallbackTimer?.cancel();
    _confirmTimer?.cancel();
    _generationSub?.cancel();
    _videoParamsSub?.cancel();
    _positionSub?.cancel();
    _bufferingSub?.cancel();

    if (mounted && !_posterOpacity.isCompleted) {
      _posterOpacity.forward();
    }

    final player = widget.service.player;
    _videoParamsSub = player.stream.videoParams.listen((p) {
      final w = p.dw ?? p.w;
      final h = p.dh ?? p.h;
      if (w != null && h != null && w > 0 && h > 0) {
        _paramsReady = true;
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

    // 兜底：极少数媒体（如无视频轨或原生回调缺失）不能一直停留在封面。
    _fallbackTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted || gen != _generation || _frameReady) return;
      // 尚未发起新 open（如非激活 Tab 仅切页预热）时保持封面，不露出上一集的旧帧
      if (gen > 1 &&
          widget.service.playGeneration == _armedPlayGeneration) {
        return;
      }
      _scheduleFirstFrameConfirm(gen, Duration.zero);
    });

    _checkFirstFrame(gen);
  }

  void _checkFirstFrame(int gen) {
    if (gen != _generation || _frameReady || !mounted) return;
    final rect = _platform?.rect.value;
    final surfaceReady = rect != null && rect.width > 1 && rect.height > 1;
    if (!_paramsReady || !surfaceReady) return;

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
    return Stack(
      fit: StackFit.expand,
      children: [
        Video(
          controller: _controller,
          fit: widget.fit,
          aspectRatio: widget.aspectRatio,
          // 关闭 media_kit 内置控制层，避免播放/快进按钮常驻遮挡画面；
          // 控制交互统一由外层页面自行绘制。
          controls: NoVideoControls,
        ),
        if (widget.poster != null)
          AnimatedBuilder(
            animation: _posterOpacity,
            builder: (context, child) => IgnorePointer(
              child: Opacity(
                opacity: _posterOpacity.value,
                child: child,
              ),
            ),
            child: widget.poster,
          ),
      ],
    );
  }
}

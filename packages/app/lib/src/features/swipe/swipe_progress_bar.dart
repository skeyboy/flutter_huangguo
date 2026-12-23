import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 刷剧底部进度条：
/// - 直接监听播放器的 positionStream / durationStream 展示进度与时间；
/// - 支持点击定位、横向拖动、长按后拖动；
/// - 拖动/长按拖动过程中在拇指上方实时显示预览时间气泡（不立即 seek），
///   松手后才通过 [onSeek] 回调 seek 到对应位置。
class SwipeProgressBar extends StatefulWidget {
  const SwipeProgressBar({
    super.key,
    required this.positionStream,
    required this.durationStream,
    required this.onSeek,
    this.initialPosition = Duration.zero,
    this.initialDuration = Duration.zero,
    this.enabled = true,
  });

  final Stream<Duration> positionStream;
  final Stream<Duration> durationStream;

  /// 松手后触发（拖动预览期间不会触发）
  final ValueChanged<Duration> onSeek;
  final Duration initialPosition;
  final Duration initialDuration;
  final bool enabled;

  @override
  State<SwipeProgressBar> createState() => _SwipeProgressBarState();
}

class _SwipeProgressBarState extends State<SwipeProgressBar> {
  static const double _height = 40;
  static const double _trackTop = 26;
  static const double _trackHeight = 3;
  static const double _thumbRadius = 5;
  static const double _thumbCenterY = _trackTop + _trackHeight / 2;
  static const double _bubbleWidth = 68;

  /// 非空表示正在拖动/长按预览（0~1）
  double? _dragRatio;
  double _dragAnchorDx = 0;
  double _dragAnchorRatio = 0;

  double _ratioFromDx(double dx, double width) {
    final usable = width - _thumbRadius * 2;
    if (usable <= 0) return 0;
    return ((dx - _thumbRadius) / usable).clamp(0.0, 1.0).toDouble();
  }

  void _beginPreview(double dx, double width, Duration duration) {
    if (!widget.enabled || duration.inMilliseconds <= 0) return;
    final ratio = _ratioFromDx(dx, width);
    _dragAnchorDx = dx;
    _dragAnchorRatio = ratio;
    setState(() => _dragRatio = ratio);
  }

  void _updatePreview(double dx, double width, Duration duration) {
    if (_dragRatio == null) return;
    if (!widget.enabled || duration.inMilliseconds <= 0) return;
    final usable = width - _thumbRadius * 2;
    if (usable <= 0) return;
    // 以手势被识别时的位置为锚点累加位移，避免越过 touch slop 后进度突跳。
    final ratio = (_dragAnchorRatio + (dx - _dragAnchorDx) / usable)
        .clamp(0.0, 1.0)
        .toDouble();
    setState(() => _dragRatio = ratio);
  }

  void _commitPreview(Duration duration) {
    final ratio = _dragRatio;
    if (ratio == null) return;
    setState(() => _dragRatio = null);
    final totalMs = duration.inMilliseconds;
    if (!widget.enabled || totalMs <= 0) return;
    widget.onSeek(Duration(milliseconds: (totalMs * ratio).round()));
  }

  void _cancelPreview() {
    if (_dragRatio == null) return;
    setState(() => _dragRatio = null);
  }

  static String _fmt(Duration d) {
    if (d < Duration.zero) d = Duration.zero;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: widget.durationStream,
      initialData: widget.initialDuration,
      builder: (context, durSnap) {
        final duration = durSnap.data ?? widget.initialDuration;
        return StreamBuilder<Duration>(
          stream: widget.positionStream,
          initialData: widget.initialPosition,
          builder: (context, posSnap) {
            final position = posSnap.data ?? widget.initialPosition;
            final totalMs = duration.inMilliseconds;
            final dragging = _dragRatio != null;
            final double shownRatio;
            if (dragging) {
              shownRatio = _dragRatio!;
            } else if (totalMs > 0) {
              shownRatio = (position.inMilliseconds / totalMs)
                  .clamp(0.0, 1.0)
                  .toDouble();
            } else {
              shownRatio = 0;
            }
            final previewPos = dragging
                ? Duration(milliseconds: (totalMs * shownRatio).round())
                : position;
            const timeStyle = TextStyle(
              color: Colors.white70,
              fontSize: 11,
              height: 1.2,
            );

            return SizedBox(
              height: _height,
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(_fmt(previewPos), style: timeStyle),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final usable = math.max(1.0, width - _thumbRadius * 2);
                        final ratio = shownRatio.clamp(0.0, 1.0).toDouble();
                        final thumbX = _thumbRadius + usable * ratio;
                        final filledWidth = (usable * ratio)
                            .clamp(0.0, width)
                            .toDouble();
                        final maxBubbleLeft = math.max(
                          0.0,
                          width - _bubbleWidth,
                        );
                        final bubbleLeft = (thumbX - _bubbleWidth / 2)
                            .clamp(0.0, maxBubbleLeft)
                            .toDouble();

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) {
                            if (!widget.enabled || totalMs <= 0) return;
                            final r = _ratioFromDx(d.localPosition.dx, width);
                            widget.onSeek(
                              Duration(milliseconds: (totalMs * r).round()),
                            );
                          },
                          onHorizontalDragStart: (d) => _beginPreview(
                            d.localPosition.dx,
                            width,
                            duration,
                          ),
                          onHorizontalDragUpdate: (d) => _updatePreview(
                            d.localPosition.dx,
                            width,
                            duration,
                          ),
                          onHorizontalDragEnd: (_) => _commitPreview(duration),
                          onHorizontalDragCancel: _cancelPreview,
                          onLongPressStart: (d) => _beginPreview(
                            d.localPosition.dx,
                            width,
                            duration,
                          ),
                          onLongPressMoveUpdate: (d) => _updatePreview(
                            d.localPosition.dx,
                            width,
                            duration,
                          ),
                          onLongPressEnd: (_) => _commitPreview(duration),
                          onLongPressCancel: _cancelPreview,
                          child: SizedBox(
                            height: _height,
                            width: width,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // 轨道底
                                Positioned(
                                  left: _thumbRadius,
                                  right: _thumbRadius,
                                  top: _trackTop,
                                  height: _trackHeight,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(
                                        _trackHeight,
                                      ),
                                    ),
                                  ),
                                ),
                                // 已播放进度
                                Positioned(
                                  left: _thumbRadius,
                                  top: _trackTop,
                                  height: _trackHeight,
                                  width: filledWidth,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        _trackHeight,
                                      ),
                                    ),
                                  ),
                                ),
                                // 拇指
                                Positioned(
                                  left: thumbX - _thumbRadius,
                                  top: _thumbCenterY - _thumbRadius,
                                  width: _thumbRadius * 2,
                                  height: _thumbRadius * 2,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x59000000),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // 拖动时的预览时间气泡（拇指上方）
                                if (dragging)
                                  Positioned(
                                    left: bubbleLeft,
                                    top: 0,
                                    width: _bubbleWidth,
                                    child: Container(
                                      height: 20,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.black87,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: Colors.white24,
                                          width: 0.6,
                                        ),
                                      ),
                                      child: Text(
                                        _fmt(previewPos),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          height: 1.2,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _fmt(duration),
                      textAlign: TextAlign.right,
                      style: timeStyle,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

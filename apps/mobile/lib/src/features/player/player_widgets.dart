import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 播放器时钟格式：不足 1 小时用 `mm:ss`，超过 1 小时用 `h:mm:ss`。
String formatPlayerClock(Duration d) {
  final total = d.inSeconds;
  if (total <= 0) return '00:00';
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// 圆形玻璃质感图标按钮（返回 / 全屏等），热区固定 44dp。
class PlayerGlassButton extends StatelessWidget {
  const PlayerGlassButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 40,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.32),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: size * 0.55),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null || tooltip!.isEmpty) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// 竖屏「更多」菜单：对齐红果短剧播放页的倍速 / 自动连播 / 评论 / 横屏入口。
///
/// 菜单值约定：`speed:<倍数>`、`autoNext`、`comment`、`landscape`，
/// 由页面统一分发，避免多处重复维护状态。
class PlayerPortraitMoreMenu extends StatelessWidget {
  const PlayerPortraitMoreMenu({
    super.key,
    required this.t,
    required this.speed,
    required this.playbackSpeeds,
    required this.autoPlayNext,
    required this.showLandscape,
    required this.onSelected,
  });

  static const Key menuButtonKey = Key('player-portrait-more');
  static const Key autoNextItemKey = Key('player-portrait-auto-next');
  static const Key commentItemKey = Key('player-portrait-comment');
  static const Key landscapeItemKey = Key('player-portrait-landscape');
  static ValueKey<String> speedItemKey(double speed) =>
      ValueKey('player-portrait-speed-$speed');

  final Translations t;
  final double speed;
  final List<double> playbackSpeeds;
  final bool autoPlayNext;
  final bool showLandscape;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: menuButtonKey,
      tooltip: t.player.more,
      color: const Color(0xFF1C1F24),
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            t.player.speed,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ),
        for (final s in playbackSpeeds)
          PopupMenuItem<String>(
            key: speedItemKey(s),
            value: 'speed:$s',
            child: _menuRow('${s}x', selected: s == speed),
          ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          key: autoNextItemKey,
          value: 'autoNext',
          child: _menuRow(
            '${t.player.autoPlayNext} · ${autoPlayNext ? t.player.on : t.player.off}',
            selected: autoPlayNext,
          ),
        ),
        PopupMenuItem<String>(
          key: commentItemKey,
          value: 'comment',
          child: _menuRow(t.desktop.comments),
        ),
        if (showLandscape)
          PopupMenuItem<String>(
            key: landscapeItemKey,
            value: 'landscape',
            child: _menuRow(t.player.landscape),
          ),
      ],
      child: Semantics(
        button: true,
        label: t.player.more,
        child: Tooltip(
          message: t.player.more,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.more_horiz_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    if (speed != 1.0)
                      Positioned(
                        right: 1,
                        bottom: 2,
                        child: Text(
                          '${speed}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuRow(String label, {bool selected = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white70,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        if (selected)
          const Icon(Icons.check_rounded, size: 16, color: Colors.white),
      ],
    );
  }
}

/// 剧集进度点：当前集为主题色胶囊，已看半透明，未看 30% 白。
/// 集数很多时只展示以当前集为中心的滑动窗口（最多 [maxDots] 个）。
class EpisodeDots extends StatelessWidget {
  const EpisodeDots({
    super.key,
    required this.index,
    required this.total,
    required this.color,
    this.maxDots = 9,
  });

  final int index;
  final int total;
  final Color color;
  final int maxDots;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    final visible = total < maxDots ? total : maxDots;
    var start = index - visible ~/ 2;
    if (start < 0) start = 0;
    if (start + visible > total) start = total - visible;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(visible, (i) {
        final idx = start + i;
        final current = idx == index;
        final watched = idx < index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: current ? 14 : 5,
          height: 5,
          decoration: BoxDecoration(
            color: current
                ? color
                : (watched
                      ? Colors.white.withValues(alpha: 0.55)
                      : Colors.white.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

/// 拖动 / 双击时的悬浮时间气泡。
class PlayerTimeBubble extends StatelessWidget {
  const PlayerTimeBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// 竖屏底部 2dp 细进度条：热区 32dp，拖动时轨道加粗并出现滑块与时间气泡。
class ThinProgressBar extends StatefulWidget {
  const ThinProgressBar({
    super.key,
    required this.position,
    required this.duration,
    required this.activeColor,
    required this.onSeekStart,
    required this.onSeekPreview,
    required this.onSeekEnd,
  });

  final Duration position;
  final Duration duration;
  final Color activeColor;

  /// 以下回调均以毫秒为单位
  final ValueChanged<double> onSeekStart;
  final ValueChanged<double> onSeekPreview;
  final ValueChanged<double> onSeekEnd;

  @override
  State<ThinProgressBar> createState() => _ThinProgressBarState();
}

class _ThinProgressBarState extends State<ThinProgressBar> {
  bool _dragging = false;
  double _dragMs = 0;

  double _msAt(double dx, double width, double maxMs) {
    if (width <= 0 || maxMs <= 0) return 0;
    return dx.clamp(0.0, width) / width * maxMs;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxMs = widget.duration.inMilliseconds.toDouble();
        final curMs = _dragging
            ? _dragMs
            : widget.position.inMilliseconds.toDouble();
        final ratio = maxMs > 0 ? (curMs / maxMs).clamp(0.0, 1.0) : 0.0;

        void preview(double dx) {
          final ms = _msAt(dx, width, maxMs);
          setState(() => _dragMs = ms);
          widget.onSeekPreview(ms);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            if (maxMs <= 0) return;
            final ms = _msAt(d.localPosition.dx, width, maxMs);
            widget.onSeekStart(ms);
            widget.onSeekPreview(ms);
            widget.onSeekEnd(ms);
          },
          onHorizontalDragStart: (d) {
            if (maxMs <= 0) return;
            final ms = _msAt(d.localPosition.dx, width, maxMs);
            setState(() {
              _dragging = true;
              _dragMs = ms;
            });
            widget.onSeekStart(ms);
            widget.onSeekPreview(ms);
          },
          onHorizontalDragUpdate: (d) => preview(d.localPosition.dx),
          onHorizontalDragEnd: (_) {
            if (!_dragging) return;
            final ms = _dragMs;
            setState(() => _dragging = false);
            widget.onSeekEnd(ms);
          },
          onHorizontalDragCancel: () {
            if (_dragging) setState(() => _dragging = false);
          },
          child: SizedBox(
            width: width,
            height: 32,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _dragging ? 13 : 14,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    height: _dragging ? 4 : 2,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  width: width * ratio,
                  bottom: _dragging ? 13 : 14,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    height: _dragging ? 4 : 2,
                    decoration: BoxDecoration(
                      color: widget.activeColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (_dragging) ...[
                  Positioned(
                    left: (width * ratio - 5).clamp(0.0, width - 10),
                    bottom: 2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    left: (width * ratio - 30).clamp(0.0, width - 60),
                    bottom: 26,
                    child: PlayerTimeBubble(
                      text: formatPlayerClock(
                        Duration(milliseconds: _dragMs.round()),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 横屏进度条：4dp 轨道 + 14dp 滑块，拖动时滑块放大到 22dp 并浮出时间气泡。
class PlayerSeekSlider extends StatefulWidget {
  const PlayerSeekSlider({
    super.key,
    required this.position,
    required this.duration,
    required this.activeColor,
    required this.onSeekStart,
    required this.onSeekPreview,
    required this.onSeekEnd,
  });

  final Duration position;
  final Duration duration;
  final Color activeColor;
  final ValueChanged<double> onSeekStart;
  final ValueChanged<double> onSeekPreview;
  final ValueChanged<double> onSeekEnd;

  @override
  State<PlayerSeekSlider> createState() => _PlayerSeekSliderState();
}

class _PlayerSeekSliderState extends State<PlayerSeekSlider> {
  bool _dragging = false;
  double _dragMs = 0;

  double _msAt(double dx, double width, double maxMs) {
    if (width <= 0 || maxMs <= 0) return 0;
    return dx.clamp(0.0, width) / width * maxMs;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxMs = widget.duration.inMilliseconds.toDouble();
        final curMs = _dragging
            ? _dragMs
            : widget.position.inMilliseconds.toDouble();
        final ratio = maxMs > 0 ? (curMs / maxMs).clamp(0.0, 1.0) : 0.0;

        void preview(double dx) {
          final ms = _msAt(dx, width, maxMs);
          setState(() => _dragMs = ms);
          widget.onSeekPreview(ms);
        }

        final thumbSize = _dragging ? 22.0 : 14.0;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            if (maxMs <= 0) return;
            final ms = _msAt(d.localPosition.dx, width, maxMs);
            widget.onSeekStart(ms);
            widget.onSeekPreview(ms);
            widget.onSeekEnd(ms);
          },
          onHorizontalDragStart: (d) {
            if (maxMs <= 0) return;
            final ms = _msAt(d.localPosition.dx, width, maxMs);
            setState(() {
              _dragging = true;
              _dragMs = ms;
            });
            widget.onSeekStart(ms);
            widget.onSeekPreview(ms);
          },
          onHorizontalDragUpdate: (d) => preview(d.localPosition.dx),
          onHorizontalDragEnd: (_) {
            if (!_dragging) return;
            final ms = _dragMs;
            setState(() => _dragging = false);
            widget.onSeekEnd(ms);
          },
          onHorizontalDragCancel: () {
            if (_dragging) setState(() => _dragging = false);
          },
          child: SizedBox(
            width: width,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 20,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  width: width * ratio,
                  top: 20,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: widget.activeColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  left: (width * ratio - thumbSize / 2).clamp(
                    -thumbSize / 2,
                    width - thumbSize / 2,
                  ),
                  top: 22 - thumbSize / 2,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_dragging)
                  Positioned(
                    left: (width * ratio - 30).clamp(0.0, width - 60),
                    top: -14,
                    child: PlayerTimeBubble(
                      text: formatPlayerClock(
                        Duration(milliseconds: _dragMs.round()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 双击快进/快退反馈：半屏箭头 + 扩散涟漪（400ms），连续双击在同一侧累加秒数。
class SeekFlash extends StatefulWidget {
  const SeekFlash({
    super.key,
    required this.left,
    required this.seconds,
    required this.nonce,
  });

  /// null 表示隐藏；true 为左半屏（快退），false 为右半屏（快进）
  final bool? left;
  final int seconds;
  final int nonce;

  @override
  State<SeekFlash> createState() => _SeekFlashState();
}

class _SeekFlashState extends State<SeekFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant SeekFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.left != null &&
        (oldWidget.nonce != widget.nonce || oldWidget.left != widget.left)) {
      _ripple.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  Widget _half({required bool active}) {
    if (!active) return const SizedBox.expand();
    final isLeft = widget.left!;
    return Center(
      child: AnimatedBuilder(
        animation: _ripple,
        builder: (context, child) {
          final v = Curves.easeOutCubic.transform(_ripple.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: (1 - v).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.5 + v * 0.9,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isLeft
                  ? Icons.replay_10_rounded
                  : Icons.forward_10_rounded,
              size: 44,
              color: Colors.white,
            ),
            const SizedBox(height: 4),
            Text(
              '${isLeft ? '-' : '+'}${widget.seconds}s',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                shadows: [Shadow(offset: Offset(0, 1), blurRadius: 3)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.left == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: Row(
        children: [
          Expanded(child: _half(active: widget.left == true)),
          Expanded(child: _half(active: widget.left == false)),
        ],
      ),
    );
  }
}

/// 播放页控制层门控：
/// - 竖屏：右侧互动栏 [portraitInteractionBar] 与底部信息/进度 [portraitBottomInfo]
///   常驻，不随 [showControls] 淡出；顶部返回与中央播放按钮等 [chrome] 随
///   [showControls] 淡出并停止接收点击。
/// - 横屏：所有控制层统一随 [showControls] 显隐，避免遮挡横屏画面；
///   [locked] 时隐藏除解锁提示外的全部控件。
///
/// 对齐红果短剧竖屏「右侧互动栏常显」与横屏「沉浸自动隐藏」交互。
class PlayerControlOverlay extends StatelessWidget {
  const PlayerControlOverlay({
    super.key,
    required this.showControls,
    required this.landscape,
    required this.locked,
    required this.chrome,
    this.portraitInteractionBar,
    this.portraitBottomInfo,
    this.portraitHeartBurst,
  });

  final bool showControls;
  final bool landscape;
  final bool locked;
  final Widget chrome;
  final Widget? portraitInteractionBar;
  final Widget? portraitBottomInfo;
  final Widget? portraitHeartBurst;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!locked)
          Positioned.fill(
            child: IgnorePointer(
              key: const Key('player-chrome-gate'),
              ignoring: !showControls,
              child: AnimatedOpacity(
                key: const Key('player-chrome-opacity'),
                opacity: showControls ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: AnimatedSlide(
                  offset: showControls
                      ? Offset.zero
                      : const Offset(0, 0.012),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: chrome,
                ),
              ),
            ),
          ),
        if (!landscape && !locked) ...[
          if (portraitInteractionBar != null) portraitInteractionBar!,
          if (portraitBottomInfo != null) portraitBottomInfo!,
        ],
        if (!landscape && portraitHeartBurst != null) portraitHeartBurst!,
      ],
    );
  }
}

/// 竖屏双击点赞：红心弹跳 + 扩散涟漪（560ms），对齐红果短剧双击点赞反馈。
/// 用 [LikeHeartBurst] 的 key 区分每次双击，实例创建即播放一次动画。
class LikeHeartBurst extends StatefulWidget {
  const LikeHeartBurst({
    super.key,
    required this.position,
  });

  /// 双击落点（画面局部坐标）；为 null 时默认画面中心偏上
  final Offset? position;

  @override
  State<LikeHeartBurst> createState() => _LikeHeartBurstState();
}

class _LikeHeartBurstState extends State<LikeHeartBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final v = _controller.value;
          if (v >= 1) return const SizedBox.shrink();
          final eased = Curves.easeOutBack.transform(v.clamp(0.0, 1.0));
          final opacity = (1 - v * v).clamp(0.0, 1.0);
          final size = MediaQuery.sizeOf(context);
          final center =
              widget.position ?? Offset(size.width / 2, size.height * 0.45);
          return Stack(
            children: [
              Positioned(
                left: center.dx - 62,
                top: center.dy - 62,
                child: Opacity(
                  opacity: (opacity * 0.4).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.5 + v * 1.3,
                    child: const SizedBox(
                      width: 124,
                      height: 124,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFFF4D6D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: center.dx - 34,
                top: center.dy - 34,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: (0.4 + eased * 0.75).clamp(0.0, 1.4),
                    child: const Icon(
                      Icons.favorite_rounded,
                      size: 68,
                      color: Color(0xFFFF4D6D),
                      shadows: [Shadow(offset: Offset(0, 2), blurRadius: 8)],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 长按 2× 倍速：顶部居中胶囊（淡入 + 进度环）。
class BoostCapsule extends StatelessWidget {
  const BoostCapsule({
    super.key,
    required this.visible,
    required this.speed,
    required this.label,
  });

  final bool visible;
  final double speed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: visible ? 1 : 0.92,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${speed.toStringAsFixed(1)}x $label',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 横屏左半屏上下滑调亮度 / 右半屏调音量的浮层指示。
class VerticalAdjustIndicator extends StatelessWidget {
  const VerticalAdjustIndicator({
    super.key,
    required this.visible,
    required this.icon,
    required this.label,
    required this.value,
  });

  final bool visible;
  final IconData icon;
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.64),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              SizedBox(
                width: 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: value.clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 40,
                child: Text(
                  '${(value.clamp(0.0, 1.0) * 100).round()}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 锁屏状态下单击后出现的「点击解锁」提示胶囊。
class UnlockHintPill extends StatelessWidget {
  const UnlockHintPill({
    super.key,
    required this.visible,
    required this.label,
    required this.onTap,
  });

  final bool visible;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 150),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            unawaited(HapticFeedback.lightImpact());
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_open_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 横屏中央主播放/暂停按钮（48dp 圆形）。
class PlayerPlayPauseButton extends StatelessWidget {
  const PlayerPlayPauseButton({
    super.key,
    required this.playing,
    required this.onTap,
    this.size = 48,
  });

  final bool playing;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: playing
                ? Colors.white.withValues(alpha: 0.2)
                : Colors.black.withValues(alpha: 0.44),
            shape: BoxShape.circle,
            border: playing
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.5)),
          ),
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: playing ? size * 0.6 : size * 0.66,
          ),
        ),
      ),
    );
  }
}

/// 横屏底部「图标 + 文案」功能按钮，热区至少 48×44。
class PlayerControlChip extends StatelessWidget {
  const PlayerControlChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  /// 供 PopupMenuButton 复用的静态外观
  static Widget content({
    required IconData icon,
    required String label,
    bool compact = false,
  }) {
    // PopupMenuButton 的 child 会被限制为 40dp 高，图标 + 文案必须压在 40dp 内，
    // 否则横屏控制栏会出现 RenderFlex overflowed on the bottom。
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            if (!compact) ...[
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onTap();
      },
      child: content(icon: icon, label: label, compact: compact),
    );
  }
}

/// 横屏上一集 / 下一集按钮（无更多集时置灰且不可点），对齐红果短剧横屏切集。
class _LandscapeSkipButton extends StatelessWidget {
  const _LandscapeSkipButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled
          ? () {
              unawaited(HapticFeedback.selectionClick());
              onTap();
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 40,
        height: 44,
        child: Center(
          child: Icon(
            icon,
            color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.35),
            size: 22,
          ),
        ),
      ),
    );
  }
}

/// 横屏底部控制栏：进度条 + 播放/上下集/倍速/选集/锁屏/更多按钮。
///
/// 横屏宽度可能很窄（折叠屏外屏、分屏、刘海屏左右安全区），按钮行按可用宽度
/// 自适应压缩间距并在极窄时切换为纯图标；同时允许横向滚动，避免任何宽度下
/// 出现 `RenderFlex overflowed` 或按钮不可达。
class LandscapeControlBar extends StatelessWidget {
  const LandscapeControlBar({
    super.key,
    required this.position,
    required this.duration,
    required this.accent,
    required this.playing,
    required this.speed,
    required this.playbackSpeeds,
    required this.episodesLabel,
    required this.lockLabel,
    required this.speedLabel,
    required this.moreLabel,
    required this.commentLabel,
    required this.backLabel,
    required this.onPlayPause,
    required this.onSeekStart,
    required this.onSeekPreview,
    required this.onSeekEnd,
    required this.onSpeedSelected,
    required this.onEpisodesTap,
    required this.onLockTap,
    required this.onMoreSelected,
    this.showBackItem = true,
    this.onPrevEpisode,
    this.onNextEpisode,
    this.canPrevEpisode = false,
    this.canNextEpisode = false,
  });

  final Duration position;
  final Duration duration;
  final Color accent;
  final bool playing;
  final double speed;
  final List<double> playbackSpeeds;
  final String episodesLabel;
  final String lockLabel;
  final String speedLabel;
  final String moreLabel;
  final String commentLabel;
  final String backLabel;
  final bool showBackItem;
  final VoidCallback? onPrevEpisode;
  final VoidCallback? onNextEpisode;
  final bool canPrevEpisode;
  final bool canNextEpisode;

  final VoidCallback onPlayPause;
  final ValueChanged<double> onSeekStart;
  final ValueChanged<double> onSeekPreview;
  final ValueChanged<double> onSeekEnd;
  final ValueChanged<double> onSpeedSelected;
  final VoidCallback onEpisodesTap;
  final VoidCallback onLockTap;
  final ValueChanged<String> onMoreSelected;

  @override
  Widget build(BuildContext context) {
    const timeStyle = TextStyle(
      color: Colors.white,
      fontSize: 12,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // 紧凑：省略文案 + 压缩间距；中等：保留文案 + 压缩间距；宽松：标准间距
        final compact = width < 440;
        final gap = width < 440 ? 6.0 : (width < 600 ? 12.0 : 24.0);
        final topPad = constraints.maxHeight < 180 ? 8.0 : 28.0;

        return Padding(
          padding: EdgeInsets.fromLTRB(16, topPad, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 46,
                    child: Text(
                      formatPlayerClock(position),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: timeStyle,
                    ),
                  ),
                  Expanded(
                    child: PlayerSeekSlider(
                      position: position,
                      duration: duration,
                      activeColor: accent,
                      onSeekStart: onSeekStart,
                      onSeekPreview: onSeekPreview,
                      onSeekEnd: onSeekEnd,
                    ),
                  ),
                  SizedBox(
                    width: 46,
                    child: Text(
                      formatPlayerClock(duration),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: timeStyle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 48,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 8),
                      PlayerPlayPauseButton(
                        playing: playing,
                        onTap: onPlayPause,
                      ),
                      if (onPrevEpisode != null) ...[
                        SizedBox(width: gap),
                        _LandscapeSkipButton(
                          icon: Icons.skip_previous_rounded,
                          enabled: canPrevEpisode,
                          onTap: onPrevEpisode!,
                        ),
                      ],
                      if (onNextEpisode != null) ...[
                        SizedBox(width: gap),
                        _LandscapeSkipButton(
                          icon: Icons.skip_next_rounded,
                          enabled: canNextEpisode,
                          onTap: onNextEpisode!,
                        ),
                      ],
                      SizedBox(width: gap),
                      PopupMenuButton<double>(
                        tooltip: speedLabel,
                        color: const Color(0xFF1C1F24),
                        initialValue: speed,
                        padding: EdgeInsets.zero,
                        onSelected: onSpeedSelected,
                        itemBuilder: (context) => playbackSpeeds
                            .map(
                              (s) => PopupMenuItem<double>(
                                value: s,
                                child: Text(
                                  '${s}x',
                                  style: TextStyle(
                                    color: s == speed
                                        ? Colors.white
                                        : Colors.white70,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        child: PlayerControlChip.content(
                          icon: Icons.speed_rounded,
                          label: '${speed}x',
                          compact: compact,
                        ),
                      ),
                      SizedBox(width: gap),
                      PlayerControlChip(
                        icon: Icons.playlist_play_rounded,
                        label: episodesLabel,
                        compact: compact,
                        onTap: onEpisodesTap,
                      ),
                      SizedBox(width: gap),
                      PlayerControlChip(
                        icon: Icons.lock_outline_rounded,
                        label: lockLabel,
                        compact: compact,
                        onTap: onLockTap,
                      ),
                      if (showBackItem) ...[
                        SizedBox(width: gap),
                        PopupMenuButton<String>(
                          tooltip: moreLabel,
                          color: const Color(0xFF1C1F24),
                          padding: EdgeInsets.zero,
                          onSelected: onMoreSelected,
                          itemBuilder: (context) => [
                            PopupMenuItem<String>(
                              value: 'comment',
                              child: Text(
                                commentLabel,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'portrait',
                              child: Text(
                                backLabel,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                          ],
                          child: PlayerControlChip.content(
                            icon: Icons.more_horiz_rounded,
                            label: moreLabel,
                            compact: compact,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

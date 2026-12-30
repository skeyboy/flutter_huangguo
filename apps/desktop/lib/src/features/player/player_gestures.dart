import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:material_ui/material_ui.dart';

import 'player_session.dart';

/// 桌面播放器手势层（红果交互的 PC 转译）。
///
/// 位于视频之上、浮层之下，统一处理：
/// - 单击：播放/暂停并唤出控制层；锁屏态仅显示解锁提示；
/// - 双击（250ms 消歧）：切换全屏，不触发两次播放切换；
/// - 右键长按 ≥300ms：临时 2× 倍速，松手/取消恢复；
/// - 滚轮：切上一/下一集（300ms 节流）；Shift+滚轮 ±5s seek。
///
/// [Timer] 而非 `DateTime.now()` 做节流，保证在 fake async 的 widget 测试中
/// 也能随 `tester.pump` 推进。
class PlayerGestures extends StatefulWidget {
  const PlayerGestures({
    super.key,
    required this.session,
    required this.child,
    this.onToggleFullscreen,
  });

  final PlayerSession session;
  final Widget child;
  final VoidCallback? onToggleFullscreen;

  @override
  State<PlayerGestures> createState() => _PlayerGesturesState();
}

class _PlayerGesturesState extends State<PlayerGestures> {
  /// 单击/双击消歧窗口：250ms 内第二次点击视为双击并取消待执行的单击。
  static const Duration _doubleTapWindow = Duration(milliseconds: 250);

  /// 右键长按触发临时倍速的门槛。
  static const Duration _boostHoldDelay = Duration(milliseconds: 300);

  /// 滚轮切集节流。
  static const Duration _wheelThrottle = Duration(milliseconds: 300);

  Timer? _singleTapTimer;
  Timer? _boostTimer;
  Timer? _wheelTimer;
  int? _boostPointer;
  bool _boostActive = false;

  PlayerSession get _session => widget.session;

  bool get _blockedByMode =>
      _session.locked || _session.cleanScreen || _session.panelOpen;

  bool get _editingText {
    final primary = FocusManager.instance.primaryFocus;
    return primary?.context
            ?.findAncestorWidgetOfExactType<EditableText>() !=
        null;
  }

  @override
  void dispose() {
    _singleTapTimer?.cancel();
    _boostTimer?.cancel();
    _wheelTimer?.cancel();
    if (_boostActive) _session.setBoost(false);
    super.dispose();
  }

  void _onTap() {
    _singleTapTimer?.cancel();
    if (_singleTapTimer != null) {
      // 250ms 内的第二次点击：双击全屏，取消待执行的单击。
      _singleTapTimer = null;
      if (!_blockedByMode && _session.controller.available) {
        widget.onToggleFullscreen?.call();
      }
      return;
    }
    _singleTapTimer = Timer(_doubleTapWindow, () {
      _singleTapTimer = null;
      _onSingleTap();
    });
  }

  void _onSingleTap() {
    if (_session.locked) {
      // 锁屏态：不切换播放，仅唤出解锁提示（由浮层按 controlsVisible 渲染）。
      _session.showControls();
      _session.scheduleControlsHide();
      return;
    }
    if (!_session.controller.available) return;
    _session.togglePlay();
    _session.showControls();
    _session.scheduleControlsHide();
  }

  bool _isSecondary(PointerEvent event) =>
      (event.buttons & kSecondaryMouseButton) != 0;

  void _onPointerDown(PointerDownEvent event) {
    if (!_isSecondary(event)) return;
    _boostTimer?.cancel();
    _boostPointer = event.pointer;
    if (_session.locked || _session.panelOpen || !_session.controller.available) {
      return;
    }
    _boostTimer = Timer(_boostHoldDelay, () {
      if (_boostPointer != event.pointer || _session.locked ||
          _session.panelOpen || !_session.controller.available) {
        return;
      }
      _boostActive = true;
      _session.setBoost(true);
    });
  }

  void _endBoost(int pointer) {
    if (_boostPointer != null && _boostPointer != pointer) return;
    _boostTimer?.cancel();
    _boostTimer = null;
    _boostPointer = null;
    if (!_boostActive) return;
    _boostActive = false;
    _session.setBoost(false);
  }

  void _onPointerUp(PointerUpEvent event) => _endBoost(event.pointer);
  void _onPointerCancel(PointerCancelEvent event) => _endBoost(event.pointer);

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (_blockedByMode || _editingText) return;
    final dy = event.scrollDelta.dy;
    if (dy == 0) return;

    if (HardwareKeyboard.instance.isShiftPressed) {
      _session.seekBy(Duration(seconds: dy > 0 ? 5 : -5));
      _session.showControls();
      _session.scheduleControlsHide();
      return;
    }

    // 滚轮切集 300ms 节流，防止触控板惯性滚动连跳多集。
    if (_wheelTimer?.isActive ?? false) return;
    _wheelTimer = Timer(_wheelThrottle, () {
      _wheelTimer = null;
    });
    if (dy > 0) {
      _session.playNext();
    } else {
      _session.playPrevious();
    }
    _session.showControls();
    _session.scheduleControlsHide();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      onPointerSignal: _onPointerSignal,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: widget.child,
      ),
    );
  }
}

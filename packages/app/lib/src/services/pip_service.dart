import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 悬浮窗（Android 画中画 PiP）控制动作。
enum PipAction { pause, play, close, returnToApp }

/// Android 悬浮窗播放桥接服务。
///
/// 与原生 `MainActivity` 通过 `hg_pip` MethodChannel 通信：
/// - 原生在用户离开应用（`onUserLeaveHint` / `setAutoEnterEnabled`）时自动进入 PiP；
/// - PiP 窗口按钮（暂停/播放、回到应用、关闭播放）通过广播回传到 [actionStream]；
/// - 非 Android 平台所有调用均为安全空操作。
class PipService {
  PipService._();

  static final PipService instance = PipService._();

  static const MethodChannel _channel = MethodChannel('hg_pip');

  final StreamController<bool> _modeController =
      StreamController<bool>.broadcast();
  final StreamController<PipAction> _actionController =
      StreamController<PipAction>.broadcast();
  final StreamController<void> _appStoppedController =
      StreamController<void>.broadcast();

  Stream<bool> get modeStream => _modeController.stream;
  Stream<PipAction> get actionStream => _actionController.stream;

  /// Activity 真正 `onStop()`（非 PiP）时触发，用于暂停后台播放。
  Stream<void> get appStoppedStream => _appStoppedController.stream;

  bool _inPip = false;
  bool get inPip => _inPip;

  bool _initialized = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    if (!_isAndroid) return;
    _channel.setMethodCallHandler(_onMethodCall);
  }

  Future<bool> get isAvailable async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isInPip() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isInPip') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 同步自动进入 PiP 的资格、当前播放态与画面宽高比到原生层。
  Future<bool> setPipEnabled({
    required bool enabled,
    required bool playing,
    int aspectWidth = 9,
    int aspectHeight = 16,
  }) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('setPipEnabled', {
            'enabled': enabled,
            'playing': playing,
            'aspectWidth': aspectWidth,
            'aspectHeight': aspectHeight,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> enterPip() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('enterPip') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// 将应用切回前台，系统随之退出 PiP，播放实例保持不变。
  Future<void> exitPip() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('exitPip');
    } catch (_) {}
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onPipModeChanged':
        _inPip = call.arguments as bool? ?? false;
        _modeController.add(_inPip);
      case 'onPipAction':
        final action = switch (call.arguments as String?) {
          'pause' => PipAction.pause,
          'play' => PipAction.play,
          'close' => PipAction.close,
          'return' => PipAction.returnToApp,
          _ => null,
        };
        if (action != null) _actionController.add(action);
      case 'onAppStopped':
        _appStoppedController.add(null);
    }
    return null;
  }
}

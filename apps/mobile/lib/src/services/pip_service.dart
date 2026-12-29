import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android 悬浮窗播放桥接服务。
///
/// 与原生 `MainActivity` 通过 `hg_pip` MethodChannel 通信：
/// - 原生在用户离开应用（`onUserLeaveHint` / `setAutoEnterEnabled`）时自动进入 PiP；
/// - PiP 小窗只展示视频画面，控制完全交给系统自带的关闭与展开（回到应用）按钮，
///   App 不注册任何自定义 PiP 操作（避免与系统按钮功能重复、小窗控件杂乱）；
/// - 非 Android 平台所有调用均为安全空操作。
class PipService {
  PipService._();

  static final PipService instance = PipService._();

  static const MethodChannel _channel = MethodChannel('hg_pip');

  final StreamController<bool> _modeController =
      StreamController<bool>.broadcast();
  final StreamController<void> _appStoppedController =
      StreamController<void>.broadcast();

  /// PiP 模式变化（true = 已进入桌面小窗，false = 已退出回到全屏）。
  Stream<bool> get modeStream => _modeController.stream;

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

  /// 同步自动进入 PiP 的资格与当前画面宽高比到原生层。
  Future<bool> setPipEnabled({
    required bool enabled,
    int aspectWidth = 9,
    int aspectHeight = 16,
  }) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('setPipEnabled', {
            'enabled': enabled,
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
      case 'onAppStopped':
        _appStoppedController.add(null);
    }
    return null;
  }
}

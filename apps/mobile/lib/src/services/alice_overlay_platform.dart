import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android 原生全局悬浮球（系统级 overlay）桥接。
///
/// 悬浮球由前台服务托管，可显示在桌面与其他应用之上并自由拖动；
/// 非 Android 平台全部降级为空操作。
class AliceOverlayPlatform {
  AliceOverlayPlatform({MethodChannel? channel, bool? supported})
      : _channel = channel ?? const MethodChannel('hg_alice_overlay'),
        _supported = supported;

  final MethodChannel _channel;
  final bool? _supported;

  bool get isSupported => _supported ?? (!kIsWeb && Platform.isAndroid);

  /// 注册原生侧回调；点击悬浮球时触发 [handler]。
  void setTapHandler(VoidCallback? handler) {
    if (!isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onOverlayTap') handler?.call();
    });
  }

  /// 通知原生 Dart 侧已注册完毕，原生会补发冷启动暂存的点击事件。
  Future<void> markReady() async {
    if (!isSupported) return;
    await _invoke<void>('markReady');
  }

  Future<bool> hasPermission() async {
    if (!isSupported) return false;
    return await _invoke<bool>('hasPermission') ?? false;
  }

  /// 打开系统「显示在其他应用上层」授权页。
  Future<void> requestPermission() async {
    if (!isSupported) return;
    await _invoke<void>('requestPermission');
  }

  /// 启动全局悬浮球并显示初始请求数；无权限时返回 false。
  Future<bool> show(int count) async {
    if (!isSupported) return false;
    return await _invoke<bool>('showOverlay', count) ?? false;
  }

  Future<void> hide() async {
    if (!isSupported) return;
    await _invoke<void>('hideOverlay');
  }

  Future<void> updateCount(int count) async {
    if (!isSupported) return;
    await _invoke<void>('updateCount', count);
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

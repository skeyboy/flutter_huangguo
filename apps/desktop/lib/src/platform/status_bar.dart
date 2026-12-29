import 'dart:async';

import 'package:flutter/services.dart';

/// 与 macOS 菜单栏状态项（`NSStatusItem`）通信的桥接。
///
/// 原生侧状态项菜单提供「显示主窗口 / 播放暂停 / 上一集 / 下一集 / 退出」；
/// 播放页挂载时通过 [updatePlaybackState] 同步播放状态刷新菜单项可用性与文案，
/// 并通过 [setHandlers] 接收菜单栏下发的播放控制操作。
class DesktopStatusBar {
  DesktopStatusBar._();

  static const MethodChannel _channel = MethodChannel('hg_desktop/status_bar');

  /// 把当前播放页状态同步给原生菜单栏。
  static Future<void> updatePlaybackState({
    required bool active,
    required bool playing,
  }) async {
    try {
      await _channel.invokeMethod<void>('updatePlaybackState', {
        'active': active,
        'playing': playing,
      });
    } on MissingPluginException {
      // 非 macOS 或测试环境未注册原生实现，忽略。
    } catch (_) {
      // 通道异常不应影响播放。
    }
  }

  /// 注册菜单栏播放操作回调；全部为 null 时取消注册。
  static void setHandlers({
    VoidCallback? onTogglePlay,
    VoidCallback? onPrevious,
    VoidCallback? onNext,
  }) {
    if (onTogglePlay == null && onPrevious == null && onNext == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'togglePlay':
          onTogglePlay?.call();
        case 'previousEpisode':
          onPrevious?.call();
        case 'nextEpisode':
          onNext?.call();
      }
      return null;
    });
  }
}

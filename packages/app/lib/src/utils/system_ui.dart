import 'package:flutter/services.dart';

/// 全局系统 UI 协调：主壳进入「刷短剧」全屏时保持沉浸，播放页退出时不要把沉浸态误恢复。
class AppSystemUi {
  AppSystemUi._();

  static bool _shellImmersive = false;

  static Future<void> _apply(SystemUiMode mode) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(mode);
    } catch (_) {
      // 部分平台不支持，忽略
    }
  }

  /// 主壳切换 Tab 时调用：刷短剧 Tab 为 true（隐藏状态栏/导航栏），其它为 false。
  static Future<void> setShellImmersive(bool value) {
    _shellImmersive = value;
    return _apply(value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  /// 全屏页面（播放页）进入时使用
  static Future<void> enterImmersive() =>
      _apply(SystemUiMode.immersiveSticky);

  /// 全屏页面退出时使用：若主壳仍处于沉浸态（刷短剧 Tab），则继续保持沉浸。
  static Future<void> restoreEdgeToEdge() =>
      _apply(_shellImmersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
}

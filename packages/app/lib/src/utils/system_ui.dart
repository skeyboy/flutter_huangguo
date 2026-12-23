import 'package:flutter/services.dart';

/// 全局系统 UI 协调：主壳进入「刷短剧」全屏时保持沉浸，播放页退出时不要把沉浸态误恢复。
class AppSystemUi {
  AppSystemUi._();

  static bool _shellImmersive = false;
  static bool _shellControlsVisible = true;

  /// 横屏播放且 controls 隐藏时只隐藏状态栏，保留底部导航栏。
  static Future<void> _hideStatusBar() async {
    try {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: const [SystemUiOverlay.bottom],
      );
    } catch (_) {
      // 部分平台不支持，忽略
    }
  }

  static Future<void> _apply(SystemUiMode mode) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(mode);
    } catch (_) {
      // 部分平台不支持，忽略
    }
  }

  static Future<void> _setOrientations(
    List<DeviceOrientation> orientations,
  ) async {
    try {
      await SystemChrome.setPreferredOrientations(orientations);
    } catch (_) {
      // 部分平台不支持，忽略
    }
  }

  /// 锁定竖屏（播放页默认竖屏全屏）
  static Future<void> lockPortrait() =>
      _setOrientations(const [DeviceOrientation.portraitUp]);

  /// 允许横竖屏跟随手机旋转。
  static Future<void> allowRotation() => _setOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  /// 锁定横屏（播放页横屏全屏，允许左右两个横向方向）
  static Future<void> lockLandscape() => _setOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  /// 恢复系统默认方向策略（不限制方向，跟随系统设置）
  static Future<void> resetOrientation() => _setOrientations(const []);

  /// 根据设置应用播放方向策略。
  static Future<void> applyRotationPreference(bool followPhoneRotation) =>
      followPhoneRotation ? allowRotation() : lockPortrait();

  /// 主壳切换 Tab / 方向时调用；刷短剧横屏仅在 controls 隐藏时隐藏状态栏。
  static Future<void> setShellImmersive(
    bool value, {
    bool portrait = false,
    bool? controlsVisible,
  }) {
    _shellImmersive = value;
    if (controlsVisible != null) _shellControlsVisible = controlsVisible;
    final hideStatus = value && !portrait && !_shellControlsVisible;
    return hideStatus ? _hideStatusBar() : _apply(SystemUiMode.edgeToEdge);
  }

  /// 播放页：竖屏始终显示状态栏；横屏仅 controls 可见时显示状态栏。
  static Future<void> applyPlaybackOrientation(
    bool landscape, {
    bool controlsVisible = true,
  }) {
    return landscape && !controlsVisible
        ? _hideStatusBar()
        : _apply(SystemUiMode.edgeToEdge);
  }

  /// 全屏页面退出时恢复主壳状态；横屏刷短剧且 controls 隐藏时继续隐藏状态栏。
  static Future<void> restoreEdgeToEdge({
    bool portrait = false,
    bool controlsVisible = true,
  }) {
    final hideStatus = _shellImmersive && !portrait && !controlsVisible;
    return hideStatus ? _hideStatusBar() : _apply(SystemUiMode.edgeToEdge);
  }
}

import 'dart:async';

import 'package:flutter/services.dart';

class _Handlers {
  const _Handlers({this.onTogglePlay, this.onPrevious, this.onNext});

  final VoidCallback? onTogglePlay;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
}

/// 与 macOS 菜单栏状态项（`NSStatusItem`）通信的桥接。
///
/// 原生侧状态项菜单提供「显示主窗口 / 播放暂停 / 上一集 / 下一集 / 退出」；
/// 播放页挂载时通过 [updatePlaybackState] 同步播放状态刷新菜单项可用性与文案，
/// 并通过 [setHandlers] 或 [registerHandlers] 接收菜单栏下发的播放控制操作。
///
/// 路由切换 / 全屏页可能出现多个播放页实例，因此回调按 owner token 注册：
/// 每次注册分配单调递增的 token，菜单栏操作只分发给 token 最大的（最新）注册者；
/// 旧页面通过 [unregisterHandlers] 注销自己的 token，不会清掉新页面的回调。
class DesktopStatusBar {
  DesktopStatusBar._();

  static const MethodChannel _channel = MethodChannel('hg_desktop/status_bar');

  static final Map<int, _Handlers> _registrations = <int, _Handlers>{};
  static int _nextToken = 0;
  static bool _handlerInstalled = false;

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

  /// 注册菜单栏播放操作回调，返回本次注册的 owner token。
  ///
  /// 多实例场景（主播放页 + 全屏播放页）应保存该 token，并在页面 dispose 时调用
  /// [unregisterHandlers]；菜单栏操作只分发给最新注册的回调。
  static int registerHandlers({
    VoidCallback? onTogglePlay,
    VoidCallback? onPrevious,
    VoidCallback? onNext,
  }) {
    final token = ++_nextToken;
    _registrations[token] = _Handlers(
      onTogglePlay: onTogglePlay,
      onPrevious: onPrevious,
      onNext: onNext,
    );
    _syncChannelHandler();
    return token;
  }

  /// 按 owner token 注销对应注册，不影响其他页面；无剩余注册时清空通道 handler。
  static void unregisterHandlers(int token) {
    if (_registrations.remove(token) != null) {
      _syncChannelHandler();
    }
  }

  /// 注册菜单栏播放操作回调；全部为 null 时注销最早的遗留注册，返回 owner token。
  ///
  /// 保留旧调用方式：单实例时等价于清空回调；多实例时（如旧页面 dispose 调用
  /// `setHandlers()`）不会清掉更新页面的回调。需要精确注销请使用
  /// [registerHandlers] 与 [unregisterHandlers]。
  static int? setHandlers({
    VoidCallback? onTogglePlay,
    VoidCallback? onPrevious,
    VoidCallback? onNext,
  }) {
    if (onTogglePlay == null && onPrevious == null && onNext == null) {
      if (_registrations.isNotEmpty) {
        // 旧调用无法携带 owner 身份，只回收最早的一次注册；仅当它也是最后一次
        // 注册时才会真正清空通道 handler，避免误伤新页面。
        _registrations.remove(_registrations.keys.first);
        _syncChannelHandler();
      }
      return null;
    }
    return registerHandlers(
      onTogglePlay: onTogglePlay,
      onPrevious: onPrevious,
      onNext: onNext,
    );
  }

  /// 强制清空所有注册与通道 handler（测试或应用退出时使用）。
  static void clear() {
    _registrations.clear();
    _syncChannelHandler();
  }

  static void _syncChannelHandler() {
    final shouldInstall = _registrations.isNotEmpty;
    if (shouldInstall == _handlerInstalled) return;
    _handlerInstalled = shouldInstall;
    _channel.setMethodCallHandler(shouldInstall ? _dispatch : null);
  }

  static Future<void> _dispatch(MethodCall call) async {
    final token = _latestToken();
    final active = token == null ? null : _registrations[token];
    if (active != null) {
      switch (call.method) {
        case 'togglePlay':
          active.onTogglePlay?.call();
        case 'previousEpisode':
          active.onPrevious?.call();
        case 'nextEpisode':
          active.onNext?.call();
      }
    }
    return null;
  }

  static int? _latestToken() {
    int? latest;
    for (final token in _registrations.keys) {
      if (latest == null || token > latest) latest = token;
    }
    return latest;
  }
}

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_alice/alice.dart';
import 'package:flutter_alice/core/alice_core.dart';
import 'package:flutter_alice/core/alice_dio_interceptor.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:material_ui/material_ui.dart';

import 'alice_overlay_platform.dart';

/// Alice 网络请求调试器。
///
/// - 只在设置页开关打开时向 Dio 注入 [AliceDioInterceptor]，关闭时移除并清空记录；
/// - 通过独立的顶层 Navigator（[navigatorKey]）承载 Alice 全屏检查页与二级页面，
///   避免与 auto_route 的 `pages` 路由栈冲突；
/// - Android 上同时托管系统级全局悬浮球（桌面与其他应用可见、可自由拖动），
///   无悬浮窗权限或非 Android 平台时回退为 App 内悬浮气泡；
/// - 开关状态由 [TokenStore] 持久化，重启后自动恢复。
class AliceService with WidgetsBindingObserver {
  AliceService._();

  static final AliceService instance = AliceService._();

  /// 专供 Alice 使用的顶层 Navigator 键，与 auto_route 的路由栈隔离。
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final Alice _alice = Alice(navigatorKey: navigatorKey);
  final AliceDioInterceptor _interceptor = AliceCore.inst.getDioInterceptor();

  final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);

  /// 系统级悬浮球是否已成功挂载；为 true 时 App 内不再重复显示气泡。
  final ValueNotifier<bool> systemOverlayActive = ValueNotifier<bool>(false);

  Dio? _dio;
  TokenStore? _store;
  AliceOverlayPlatform? _overlay;
  int _requestCount = 0;
  int _overlayTapRetries = 0;
  bool _initialized = false;

  Future<void> init({AliceOverlayPlatform? overlay}) async {
    if (_initialized) return;
    _dio = GetIt.I<Dio>();
    _store = GetIt.I<TokenStore>();
    _initialized = true;
    // 原生全局悬浮球与 App 内检查页共用同一 navigatorKey
    AliceCore.inst.setNavigatorKey(navigatorKey);
    _overlay = overlay ?? AliceOverlayPlatform();
    _overlay!.setTapHandler(_handleOverlayTap);
    AliceCore.inst.callsSubject.stream.listen((calls) {
      _requestCount = calls.length;
      unawaited(_overlay?.updateCount(_requestCount));
    });
    WidgetsBinding.instance.addObserver(this);
    await setEnabled(_store!.aliceEnabled);
    // 通知原生 Dart 侧就绪，补发冷启动暂存的悬浮球点击事件
    await _overlay!.markReady();
  }

  Future<void> setEnabled(
    bool value, {
    bool requestPermission = false,
  }) async {
    if (enabled.value != value) {
      enabled.value = value;
    }
    final dio = _dio;
    final store = _store;
    if (dio != null) {
      if (value) {
        if (!dio.interceptors.any((e) => identical(e, _interceptor))) {
          dio.interceptors.add(_interceptor);
        }
      } else {
        dio.interceptors.removeWhere((e) => identical(e, _interceptor));
        AliceCore.inst.clears();
        AliceCore.inst.clearLogs();
        _requestCount = 0;
      }
    }
    if (store != null && store.aliceEnabled != value) {
      await store.setAliceEnabled(value);
    }
    await syncSystemOverlay(requestPermissionIfMissing: requestPermission);
  }

  /// 同步 Android 系统级悬浮球状态：
  /// - Alice 关闭或缺少悬浮窗权限时隐藏；
  /// - 已授权时展示并同步当前请求数。
  ///
  /// [requestPermissionIfMissing] 为 true 且未授权时会拉起系统授权页，
  /// 用户返回 App 后由 [didChangeAppLifecycleState] 自动补挂。
  Future<void> syncSystemOverlay({
    bool requestPermissionIfMissing = false,
  }) async {
    final overlay = _overlay;
    if (overlay == null || !overlay.isSupported) return;
    if (!enabled.value) {
      systemOverlayActive.value = false;
      await overlay.hide();
      return;
    }
    if (!await overlay.hasPermission()) {
      systemOverlayActive.value = false;
      await overlay.hide();
      if (requestPermissionIfMissing) {
        await overlay.requestPermission();
      }
      return;
    }
    final shown = await overlay.show(_requestCount);
    systemOverlayActive.value = shown;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 从系统授权页返回后自动挂载悬浮球
    if (state == AppLifecycleState.resumed && _initialized && enabled.value) {
      unawaited(syncSystemOverlay());
    }
  }

  /// 打开 Alice 请求列表（供设置页或悬浮气泡调用）。
  void showInspector() => _alice.showInspector();

  void _handleOverlayTap() {
    _overlayTapRetries = 0;
    _openInspectorWhenReady();
  }

  /// 原生悬浮球点击可能在首帧尚未构建时到达，等 Navigator 挂载后再打开检查页。
  void _openInspectorWhenReady() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigatorKey.currentState != null) {
        _alice.showInspector();
        return;
      }
      if (_overlayTapRetries++ >= 30) return;
      WidgetsBinding.instance.scheduleFrame();
      _openInspectorWhenReady();
    });
  }
}

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_alice/alice.dart';
import 'package:flutter_alice/core/alice_core.dart';
import 'package:flutter_alice/core/alice_dio_interceptor.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';

/// Alice 网络请求调试器。
///
/// - 只在设置页开关打开时向 Dio 注入 [AliceDioInterceptor]，关闭时移除并清空记录；
/// - 通过独立的顶层 Navigator（[navigatorKey]）承载 Alice 全屏检查页与二级页面，
///   避免与 auto_route 的 `pages` 路由栈冲突；
/// - 开关状态由 [TokenStore] 持久化，重启后自动恢复。
class AliceService {
  AliceService._();

  static final AliceService instance = AliceService._();

  /// 专供 Alice 使用的顶层 Navigator 键，与 auto_route 的路由栈隔离。
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final Alice _alice = Alice(navigatorKey: navigatorKey);
  final AliceDioInterceptor _interceptor = AliceCore.inst.getDioInterceptor();

  final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);

  Dio? _dio;
  TokenStore? _store;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _dio = GetIt.I<Dio>();
    _store = GetIt.I<TokenStore>();
    _initialized = true;
    await setEnabled(_store!.aliceEnabled);
  }

  Future<void> setEnabled(bool value) async {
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
      }
    }
    if (store != null && store.aliceEnabled != value) {
      await store.setAliceEnabled(value);
    }
  }

  /// 打开 Alice 请求列表（供设置页或悬浮气泡调用）。
  void showInspector() => _alice.showInspector();
}

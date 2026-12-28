import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_alice/core/alice_dio_interceptor.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/services/alice_overlay_platform.dart';
import '../lib/src/services/alice_service.dart';

/// 记录悬浮层调用次数，验证开启 Alice 不拉起系统悬浮窗授权。
class _FakeOverlay extends AliceOverlayPlatform {
  _FakeOverlay()
      : super(channel: const MethodChannel('fake_alice_overlay'), supported: true);

  bool permission = false;
  int requestPermissionCalls = 0;

  @override
  bool get isSupported => true;

  @override
  void setTapHandler(VoidCallback? handler) {}

  @override
  Future<void> markReady() async {}

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> requestPermission() async {
    requestPermissionCalls++;
  }

  @override
  Future<bool> show(int count) async => permission;

  @override
  Future<void> hide() async {}

  @override
  Future<void> updateCount(int count) async {}
}

void main() {
  testWidgets('开启 Alice 仅启用抓包与 App 内气泡，不请求系统悬浮窗权限',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = TokenStore(FlutterSecureStorage(), prefs);
    final dio = Dio();
    GetIt.I
      ..registerSingleton<TokenStore>(store)
      ..registerSingleton<Dio>(dio);
    addTearDown(() async {
      await GetIt.I.reset();
    });

    final overlay = _FakeOverlay();
    await AliceService.instance.init(overlay: overlay);
    expect(AliceService.instance.enabled.value, isFalse);

    await AliceService.instance.setEnabled(true);
    expect(AliceService.instance.enabled.value, isTrue);
    expect(store.aliceEnabled, isTrue);
    expect(
      dio.interceptors.whereType<AliceDioInterceptor>().length,
      1,
    );
    // 未授予悬浮窗权限时不应跳转系统授权页，改用 App 内悬浮气泡
    expect(overlay.requestPermissionCalls, 0);
    expect(AliceService.instance.systemOverlayActive.value, isFalse);

    // 仅当显式要求时才请求悬浮窗授权
    await AliceService.instance.setEnabled(true, requestPermission: true);
    expect(overlay.requestPermissionCalls, 1);

    await AliceService.instance.setEnabled(false);
    expect(AliceService.instance.enabled.value, isFalse);
    expect(
      dio.interceptors.whereType<AliceDioInterceptor>(),
      isEmpty,
    );
  });
}

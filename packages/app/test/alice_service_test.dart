import 'package:dio/dio.dart';
import 'package:flutter_alice/core/alice_dio_interceptor.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/services/alice_service.dart';

void main() {
  testWidgets('Alice service toggles Dio interceptor and persists preference',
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

    await AliceService.instance.init();
    expect(AliceService.instance.enabled.value, isFalse);
    expect(
      dio.interceptors.any((e) => e is AliceDioInterceptor),
      isFalse,
    );

    await AliceService.instance.setEnabled(true);
    expect(AliceService.instance.enabled.value, isTrue);
    expect(store.aliceEnabled, isTrue);
    expect(
      dio.interceptors.whereType<AliceDioInterceptor>().length,
      1,
    );

    await AliceService.instance.setEnabled(false);
    expect(AliceService.instance.enabled.value, isFalse);
    expect(store.aliceEnabled, isFalse);
    expect(
      dio.interceptors.any((e) => e is AliceDioInterceptor),
      isFalse,
    );
  });
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'crypto/edge_crypto.dart';
import 'crypto/image_crypto.dart';

/// 核心层第三方类型注册（get_it + injectable）
@module
abstract class CoreModule {
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage();

  @preResolve
  Future<SharedPreferences> get prefs => SharedPreferences.getInstance();

  @lazySingleton
  HgRuntimeConfig get runtimeConfig => HgRuntimeConfig();

  @lazySingleton
  CoverImageCrypto get coverCrypto => CoverImageCrypto();

  /// dx150 各 scope 独立会话：用 @Named 区分
  @Named('public')
  @lazySingleton
  EdgeCrypto publicCrypto() => EdgeCrypto(scope: 'public');

  @Named('dynamic')
  @lazySingleton
  EdgeCrypto dynamicCrypto() => EdgeCrypto(scope: 'dynamic');

  @Named('playback')
  @lazySingleton
  EdgeCrypto playbackCrypto() => EdgeCrypto(scope: 'playback');

  @Named('user')
  @lazySingleton
  EdgeCrypto userCrypto() => EdgeCrypto(scope: 'user');
}

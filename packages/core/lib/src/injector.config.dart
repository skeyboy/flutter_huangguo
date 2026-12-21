// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import 'config.dart' as _i574;
import 'crypto/edge_crypto.dart' as _i100;
import 'crypto/image_crypto.dart' as _i183;
import 'di_module.dart' as _i211;
import 'token_store.dart' as _i242;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> initCore({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final coreModule = _$CoreModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => coreModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => coreModule.secureStorage,
    );
    gh.lazySingleton<_i574.HgRuntimeConfig>(() => coreModule.runtimeConfig);
    gh.lazySingleton<_i183.CoverImageCrypto>(() => coreModule.coverCrypto);
    gh.lazySingleton<_i100.EdgeCrypto>(
      () => coreModule.playbackCrypto(),
      instanceName: 'playback',
    );
    gh.lazySingleton<_i242.TokenStore>(
      () => _i242.TokenStore(
        gh<_i558.FlutterSecureStorage>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i100.EdgeCrypto>(
      () => coreModule.dynamicCrypto(),
      instanceName: 'dynamic',
    );
    gh.lazySingleton<_i100.EdgeCrypto>(
      () => coreModule.userCrypto(),
      instanceName: 'user',
    );
    gh.lazySingleton<_i100.EdgeCrypto>(
      () => coreModule.publicCrypto(),
      instanceName: 'public',
    );
    return this;
  }
}

class _$CoreModule extends _i211.CoreModule {}

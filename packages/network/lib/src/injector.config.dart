// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:hg_core/hg_core.dart' as _i576;
import 'package:injectable/injectable.dart' as _i526;

import 'account_session.dart' as _i694;
import 'api/huangguo_api.dart' as _i671;
import 'di_module.dart' as _i211;
import 'edge_client.dart' as _i221;
import 'endpoint_resolver.dart' as _i483;
import 'fallback_client.dart' as _i656;
import 'repository.dart' as _i185;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt initNetwork({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final networkModule = _$NetworkModule();
    gh.lazySingleton<_i483.EndpointResolver>(
      () => _i483.EndpointResolver(
        gh<_i576.HgRuntimeConfig>(),
        gh<_i576.TokenStore>(),
      ),
    );
    gh.lazySingleton<_i361.Dio>(
      () => networkModule.dio(gh<_i576.HgRuntimeConfig>()),
    );
    gh.lazySingleton<_i694.AccountSession>(
      () => _i694.AccountSession(gh<_i576.TokenStore>()),
    );
    gh.lazySingleton<_i221.EdgeClient>(
      () => _i221.EdgeClient(
        gh<_i361.Dio>(),
        gh<_i576.TokenStore>(),
        gh<_i483.EndpointResolver>(),
        gh<_i576.EdgeCrypto>(instanceName: 'public'),
        gh<_i576.EdgeCrypto>(instanceName: 'dynamic'),
        gh<_i576.EdgeCrypto>(instanceName: 'playback'),
        gh<_i576.EdgeCrypto>(instanceName: 'user'),
      ),
    );
    gh.lazySingleton<_i671.WorkerApi>(
      () =>
          networkModule.workerApi(gh<_i361.Dio>(), gh<_i576.HgRuntimeConfig>()),
    );
    gh.lazySingleton<_i671.HuangguoApi>(
      () => networkModule.huangguoApi(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i656.FallbackClient>(
      () => _i656.FallbackClient(
        gh<_i361.Dio>(),
        gh<_i576.HgRuntimeConfig>(),
        gh<_i221.EdgeClient>(),
        gh<_i483.EndpointResolver>(),
      ),
    );
    gh.lazySingleton<_i185.HuangguoRepository>(
      () => _i185.HuangguoRepository(
        gh<_i656.FallbackClient>(),
        gh<_i221.EdgeClient>(),
        gh<_i576.HgRuntimeConfig>(),
        gh<_i694.AccountSession>(),
      ),
    );
    return this;
  }
}

class _$NetworkModule extends _i211.NetworkModule {}

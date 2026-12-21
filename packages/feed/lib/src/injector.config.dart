// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:hg_network/hg_network.dart' as _i517;
import 'package:injectable/injectable.dart' as _i526;

import 'feed_prefetcher.dart' as _i252;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt initFeed({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i252.FeedPrefetcher>(
      () => _i252.FeedPrefetcher(gh<_i517.HuangguoRepository>()),
    );
    return this;
  }
}

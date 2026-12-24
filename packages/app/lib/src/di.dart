import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import 'features/update/update_service.dart';
import 'providers/library_sync.dart';
import 'services/media_prefetch_service.dart';

final getIt = GetIt.instance;

/// 全应用依赖装配入口：按依赖顺序依次注册各 workspace 模块。
/// core 含 @preResolve 的 SharedPreferences，必须 await 完成后再注册上层。
Future<void> configureDependencies() async {
  await configureCoreDependencies(getIt);
  await configureNetworkDependencies(getIt);
  await configurePlayerDependencies(getIt);
  await configureCacheDependencies(getIt);
  await configureDatabaseDependencies(getIt);
  await configureFeedDependencies(getIt);
  if (!getIt.isRegistered<LibrarySyncService>()) {
    getIt.registerLazySingleton<LibrarySyncService>(
      () => LibrarySyncService(getIt(), getIt(), getIt()),
    );
  }
  if (!getIt.isRegistered<UpdateService>()) {
    getIt.registerLazySingleton<UpdateService>(() => UpdateService());
  }
  if (!getIt.isRegistered<MediaPrefetchService>()) {
    getIt.registerLazySingleton<MediaPrefetchService>(MediaPrefetchService.new);
  }
}

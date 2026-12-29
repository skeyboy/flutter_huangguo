import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform;
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:path_provider/path_provider.dart';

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
  await configureDatabaseDependencies(
    getIt,
    resolveDatabasePath: _resolveLibraryDatabasePath,
  );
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

/// SQLite 主库路径解析：Android 优先使用 app 专属外部 Documents 下的隐藏目录
/// `.huangguo/`（免存储权限、按 applicationId 隔离 Debug/Release），首次启动
/// 会把旧的内部 `app_flutter/hg_library.sqlite` 安全迁移过去；外部不可用时回退
/// 内部文档目录，保证 App 可用。
Future<String> _resolveLibraryDatabasePath() async {
  final location = await resolveLibraryDatabaseLocation(
    internalDocumentsPath: () async =>
        (await getApplicationDocumentsDirectory()).path,
    // 仅 Android 有 app 专属外部文件目录；其值为 getExternalFilesDir(null)，
    // 解析器会在其后追加 Documents/.huangguo。
    externalFilesPath: defaultTargetPlatform == TargetPlatform.android
        ? () async => (await getExternalStorageDirectory())?.path
        : null,
  );
  if (location.warning != null) {
    debugPrint('[hg_database] ${location.warning}');
  }
  return location.path;
}

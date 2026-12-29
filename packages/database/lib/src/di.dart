import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';
import 'repository.dart';

/// 注册本地数据库与仓储到 GetIt（均为 lazySingleton）。
///
/// [resolveDatabasePath] 用于把 SQLite 主库指向外部/内部位置；由应用层注入
/// （database 包不直接依赖 path_provider）。不传时保持 drift 默认内部目录行为。
Future<void> configureDatabaseDependencies(
  GetIt getIt, {
  Future<String> Function()? resolveDatabasePath,
}) async {
  final prefs = getIt.isRegistered<SharedPreferences>()
      ? getIt<SharedPreferences>()
      : await SharedPreferences.getInstance();

  if (!getIt.isRegistered<SharedPreferences>()) {
    getIt.registerSingleton<SharedPreferences>(prefs);
  }
  if (!getIt.isRegistered<AppDatabase>()) {
    getIt.registerLazySingleton<AppDatabase>(() {
      final native = resolveDatabasePath == null
          ? null
          : DriftNativeOptions(databasePath: resolveDatabasePath);
      return AppDatabase(driftDatabase(name: 'hg_library', native: native));
    });
  }
  if (!getIt.isRegistered<LocalLibraryRepository>()) {
    getIt.registerLazySingleton<LocalLibraryRepository>(
      () => LocalLibraryRepository(
        getIt<AppDatabase>(),
        getIt<SharedPreferences>(),
      ),
    );
  }
}

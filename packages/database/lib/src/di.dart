import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';
import 'repository.dart';

/// 注册本地数据库与仓储到 GetIt（均为 lazySingleton）。
Future<void> configureDatabaseDependencies(GetIt getIt) async {
  final prefs = getIt.isRegistered<SharedPreferences>()
      ? getIt<SharedPreferences>()
      : await SharedPreferences.getInstance();

  if (!getIt.isRegistered<SharedPreferences>()) {
    getIt.registerSingleton<SharedPreferences>(prefs);
  }
  if (!getIt.isRegistered<AppDatabase>()) {
    getIt.registerLazySingleton<AppDatabase>(
      () => AppDatabase(driftDatabase(name: 'hg_library')),
    );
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

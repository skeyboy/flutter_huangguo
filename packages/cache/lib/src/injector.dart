import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injector.config.dart';

/// 缓存模块 DI 装配（需在 core 之后调用，以便 SharedPreferences 已注册）
@InjectableInit(
  initializerName: 'initCache',
  asExtension: true,
  preferRelativeImports: true,
)
Future<void> configureCacheDependencies(GetIt getIt) async {
  await getIt.initCache();
}

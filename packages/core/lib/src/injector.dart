import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injector.config.dart';

/// 核心层依赖注册入口
@InjectableInit(
  initializerName: 'initCore',
  asExtension: true,
  preferRelativeImports: true,
)
Future<void> configureCoreDependencies(GetIt getIt) async {
  await getIt.initCore();
}

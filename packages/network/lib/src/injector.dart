import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injector.config.dart';

/// 网络层依赖注册入口
@InjectableInit(
  initializerName: 'initNetwork',
  asExtension: true,
  preferRelativeImports: true,
)
Future<void> configureNetworkDependencies(GetIt getIt) async {
  await getIt.initNetwork();
}

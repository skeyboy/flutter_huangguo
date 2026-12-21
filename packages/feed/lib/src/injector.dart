import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injector.config.dart';

/// 信息流模块 DI 装配（需在 core / network 之后调用）
@InjectableInit(
  initializerName: 'initFeed',
  asExtension: true,
  preferRelativeImports: true,
)
Future<void> configureFeedDependencies(GetIt getIt) async {
  await getIt.initFeed();
}

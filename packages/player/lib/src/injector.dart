import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injector.config.dart';

/// 播放层依赖注册入口
@InjectableInit(
  initializerName: 'initPlayer',
  asExtension: true,
  preferRelativeImports: true,
)
Future<void> configurePlayerDependencies(GetIt getIt) async {
  await getIt.initPlayer();
}

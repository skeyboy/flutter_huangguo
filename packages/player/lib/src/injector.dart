import 'package:get_it/get_it.dart';

import 'player_service.dart';

/// 播放层依赖注册入口
Future<void> configurePlayerDependencies(GetIt getIt) async {
  if (!getIt.isRegistered<PlayerService>()) {
    getIt.registerLazySingleton<PlayerService>(PlayerService.new);
  }
}

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:path_provider/path_provider.dart';

final getIt = GetIt.instance;

/// 桌面端依赖装配：与移动端共享 workspace 全部业务包，仅数据库落盘目录不同。
Future<void> configureDependencies() async {
  await configureCoreDependencies(getIt);
  await configureNetworkDependencies(getIt);
  await configurePlayerDependencies(getIt);
  await configureCacheDependencies(getIt);
  await configureDatabaseDependencies(
    getIt,
    resolveDatabasePath: () async =>
        (await getApplicationDocumentsDirectory()).path,
  );
  try {
    await getIt<HuangguoRepository>().applySiteConfig();
  } catch (e) {
    debugPrint('[desktop] applySiteConfig skipped: $e');
  }
}

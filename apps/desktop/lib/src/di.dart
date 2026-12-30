import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import 'database_path.dart';

final getIt = GetIt.instance;

/// 桌面端依赖装配：与移动端共享 workspace 全部业务包，仅数据库落盘目录不同。
Future<void> configureDependencies() async {
  await configureCoreDependencies(getIt);
  await configureNetworkDependencies(getIt);
  await configurePlayerDependencies(getIt);
  await configureCacheDependencies(getIt);
  await configureDatabaseDependencies(
    getIt,
    // 必须返回完整文件路径：传目录会让 sqlite 打开目录并抛 SqliteException(14)。
    resolveDatabasePath: resolveDesktopDatabasePath,
  );
  try {
    await getIt<HuangguoRepository>().applySiteConfig();
  } catch (e) {
    debugPrint('[desktop] applySiteConfig skipped: $e');
  }
}

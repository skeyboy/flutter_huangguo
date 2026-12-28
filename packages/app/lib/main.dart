import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'src/di.dart';
import 'src/features/player/player_slot_benchmark.dart';
import 'src/features/update/update_service.dart';
import 'src/providers/library_sync.dart';
import 'src/services/alice_service.dart';
import 'src/widgets/cover_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 语言同步判定，播放器引擎初始化与依赖装配并行，缩短首帧前等待。
  LocaleSettings.useDeviceLocaleSync();
  unawaited(PlayerService.ensureInitialized());
  await configureDependencies();

  // 视频自带 poster / 关键帧缓存落到应用文档目录，避免 systemTemp 被系统回收。
  try {
    final docs = await getApplicationDocumentsDirectory();
    VideoPosterCache.configure(directory: docs);
  } catch (_) {
    // 取不到文档目录时保留默认临时目录，不影响播放。
  }

  // 播放器槽位池 P0 基准：仅 adb 启动参数触发（debug/profile），不进入正常业务页面
  final benchConfig = await readPlayerSlotBenchConfig();
  if (benchConfig != null) {
    await PlayerService.ensureInitialized();
    runApp(PlayerSlotBenchApp(config: benchConfig));
    return;
  }

  await AliceService.instance.init();

  try {
    await GetIt.I<LibrarySyncService>().ensureAnonymous();
  } catch (_) {
    // 匿名账号初始化失败不阻塞启动
  }

  final updateService = GetIt.I<UpdateService>();
  await updateService.init();

  runApp(ProviderScope(child: HuangguoApp()));

  // 首帧后延迟预热，避免与首页首屏争抢网络带宽。
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(() async {
      try {
        final token = await GetIt.I<TokenStore>().getToken();
        if (token != null && token.isNotEmpty) {
          await GetIt.I<LibrarySyncService>().syncNow();
        }
      } catch (_) {}
    }());
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        final config = GetIt.I<HgRuntimeConfig>();
        return GetIt.I<FeedPrefetcher>().warmUp(
          aheadCount: 2,
          resolveCover: config.resolveCover,
          warmCover: HgCoverStore.cachedFile,
        );
      }),
    );
    // 每天首次启动检测版本更新（失败静默，下一次启动重试）
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 2),
        () => updateService.checkOnStartup(),
      ),
    );
  });
}

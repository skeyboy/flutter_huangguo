import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';

import 'app.dart';
import 'src/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) 语言同步判定无需 await；media_kit 引擎初始化与 DI 并行，避免串行等待
  LocaleSettings.useDeviceLocaleSync();
  unawaited(PlayerService.ensureInitialized());

  // 2) 仅 await 必须的异步 DI 装配（SharedPreferences @preResolve）
  await configureDependencies();

  runApp(ProviderScope(child: HuangguoApp()));

  // 3) 首帧后再预热刷短剧，避免与首页首屏争抢网络带宽（冷启动更快看到内容）
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(Future<void>.delayed(
      const Duration(milliseconds: 300),
      () => GetIt.I<FeedPrefetcher>().warmUp(),
    ));
  });
}

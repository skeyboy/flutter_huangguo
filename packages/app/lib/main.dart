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

  // 1) 依赖注入装配（get_it + injectable），含异步 preResolve
  await configureDependencies();

  // 2) 启动即后台预取「刷短剧」首屏（不阻塞启动）
  unawaited(GetIt.I<FeedPrefetcher>().warmUp());

  // 3) media_kit 引擎初始化
  await PlayerService.ensureInitialized();

  // 4) 使用设备语言（slang）
  await LocaleSettings.useDeviceLocale();

  runApp(
    ProviderScope(child: HuangguoApp()),
  );
}

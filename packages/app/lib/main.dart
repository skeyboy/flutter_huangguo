import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import 'app.dart';
import 'src/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) 依赖注入装配（get_it + injectable），含异步 preResolve，必须先于首帧
  await configureDependencies();

  // 2) 还原登录会话（token 来自安全存储，资料来自本地快照）
  await GetIt.I<AccountSession>().restore();

  // 3) 使用设备语言（slang），必须在 runApp 前完成以避免首帧文案闪烁
  await LocaleSettings.useDeviceLocale();

  // 3) 尽快呈现首帧，缩短冷启动 TTFF
  runApp(ProviderScope(child: HuangguoApp()));

  // 4) 非关键初始化后置到首帧之后，不阻塞 UI 启动；
  //    media_kit 引擎与刷短剧首屏预取均在后台执行，进入播放页时再做幂等兜底。
  unawaited(PlayerService.ensureInitialized());
  unawaited(GetIt.I<FeedPrefetcher>().warmUp());
}

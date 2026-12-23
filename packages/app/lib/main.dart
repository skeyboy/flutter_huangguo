import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';

import 'app.dart';
import 'src/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 语言同步判定，播放器引擎初始化与依赖装配并行，缩短首帧前等待。
  LocaleSettings.useDeviceLocaleSync();
  unawaited(PlayerService.ensureInitialized());
  await configureDependencies();

  runApp(ProviderScope(child: HuangguoApp()));

  // 首帧后延迟预热，避免与首页首屏争抢网络带宽。
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(Future<void>.delayed(
      const Duration(milliseconds: 300),
      () => GetIt.I<FeedPrefetcher>().warmUp(),
    ));
  });
}

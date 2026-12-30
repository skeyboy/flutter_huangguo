import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'src/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  LocaleSettings.useDeviceLocaleSync();
  unawaited(PlayerService.ensureInitialized());
  await configureDependencies();

  try {
    // 与数据库一致落在应用支持目录，避免 macOS 访问 ~/Documents 触发 TCC 授权。
    final support = await getApplicationSupportDirectory();
    VideoPosterCache.configure(directory: support);
  } catch (_) {
    // 应用支持目录不可用时保留默认临时目录
  }

  runApp(const ProviderScope(child: HuangguoDesktopApp()));
}

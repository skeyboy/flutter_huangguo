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
    final docs = await getApplicationDocumentsDirectory();
    VideoPosterCache.configure(directory: docs);
  } catch (_) {
    // 文档目录不可用时保留默认临时目录
  }

  runApp(const ProviderScope(child: HuangguoDesktopApp()));
}

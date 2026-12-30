import 'dart:io';

import 'package:hg_database/hg_database.dart' show libraryDatabaseFileName;
import 'package:path_provider/path_provider.dart';

/// 解析桌面端 SQLite 主库的完整文件路径。
///
/// 注意：`DriftNativeOptions.databasePath` 要求返回 **文件路径**，不能是目录；
/// 若传入目录，sqlite 会把目录当数据库文件打开并抛
/// `SqliteException(14): unable to open database file`。
///
/// 目录优先使用应用支持目录（macOS `~/Library/Application Support/<bundleId>`、
/// Windows `%APPDATA%`、Linux `~/.local/share`），避免 `~/Documents` 在 macOS
/// 受 TCC 隐私保护约束、ad-hoc 签名下可能无法写入。
Future<String> resolveDesktopDatabasePath({
  Future<Directory> Function()? supportDirectory,
  Future<Directory> Function()? fallbackDirectory,
}) async {
  Directory directory;
  try {
    directory = await (supportDirectory ?? getApplicationSupportDirectory)();
  } catch (_) {
    // 应用支持目录不可用时退回文档目录，仍然返回完整文件路径。
    directory =
        await (fallbackDirectory ?? getApplicationDocumentsDirectory)();
  }
  return databaseFileInDirectory(directory);
}

/// 确保 [directory] 存在并返回其中的 SQLite 主库文件路径。
Future<String> databaseFileInDirectory(Directory directory) async {
  if (!await directory.exists()) {
    await directory.create(recursive: true);
  }
  return '${directory.path}${Platform.pathSeparator}$libraryDatabaseFileName';
}

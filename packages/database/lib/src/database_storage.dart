import 'dart:async';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// 本地资料库 SQLite 主库文件名（与 drift 默认命名保持一致）。
const String libraryDatabaseFileName = 'hg_library.sqlite';

/// app 专属外部 Documents 目录下的隐藏文件夹名，避免被用户/清理工具误删。
const String libraryDatabaseHiddenDirectoryName = '.huangguo';

/// app 专属外部文件根目录（Android `getExternalFilesDir(null)`）下的文档子目录。
///
/// 对应 Android `Environment.DIRECTORY_DOCUMENTS`：最终路径为
/// `/storage/emulated/0/Android/data/<applicationId>/files/Documents/.huangguo/`。
const String libraryDatabaseDocumentsDirectoryName = 'Documents';

/// 迁移过程中的临时文件名后缀（与正式库同目录，保证可原子 rename）。
const String libraryDatabaseMigratingSuffix = '.migrating';

/// 数据库最终落盘位置类型。
enum LibraryDatabaseLocationKind {
  /// app 专属外部 Documents 隐藏目录中已有可用主库（含首次全新创建）。
  externalDocumentsHidden,

  /// 本次启动将旧内部库迁移到 app 专属外部 Documents 隐藏目录成功。
  migratedToExternalDocuments,

  /// 外部目录不可用或迁移失败，回退到应用内部文档目录（旧路径）。
  internalFallback,
}

/// 数据库路径解析结果。
class LibraryDatabaseLocation {
  const LibraryDatabaseLocation({
    required this.path,
    required this.kind,
    this.legacyInternalPath,
    this.warning,
  });

  /// 实际交给 drift/sqlite 打开的主库文件路径。
  final String path;

  /// 位置来源。
  final LibraryDatabaseLocationKind kind;

  /// 旧内部主库路径（`<app docs>/app_flutter/hg_library.sqlite`），便于诊断/回退。
  final String? legacyInternalPath;

  /// 回退或降级时的原因说明。
  final String? warning;

  bool get isExternal =>
      kind == LibraryDatabaseLocationKind.externalDocumentsHidden ||
      kind == LibraryDatabaseLocationKind.migratedToExternalDocuments;

  @override
  String toString() =>
      'LibraryDatabaseLocation(path: $path, kind: $kind, warning: $warning)';
}

/// 计算 app 专属外部 Documents 隐藏目录路径。
///
/// [externalFilesRoot] 应为 Android `Context.getExternalFilesDir(null)`，
/// 即 Flutter `path_provider` 的 `getExternalStorageDirectory()` 返回值。
String externalHiddenDatabaseDirectory(String externalFilesRoot) => _joinPath(
  _joinPath(externalFilesRoot, libraryDatabaseDocumentsDirectoryName),
  libraryDatabaseHiddenDirectoryName,
);

/// 计算 app 专属外部 Documents 隐藏目录下的主库文件路径。
String externalHiddenDatabasePath(String externalFilesRoot) => _joinPath(
  externalHiddenDatabaseDirectory(externalFilesRoot),
  libraryDatabaseFileName,
);

String _joinPath(String directory, String name) {
  if (directory.endsWith('/') || directory.endsWith(r'\')) {
    return '$directory$name';
  }
  return '$directory${Platform.pathSeparator}$name';
}

/// 解析本地资料库主库路径，并在需要时把旧内部库安全迁移到外部隐藏目录。
///
/// 策略：
/// 1. 优先落盘到 app 专属外部 Documents 隐藏目录（免存储权限、按 applicationId 隔离）；
/// 2. 新目录已有可用主库时直接使用（幂等，不重复覆盖迁移）；
/// 3. 新目录无主库且旧内部库存在时，检查点 WAL → 拷贝到临时文件 → 完整性校验 →
///    原子 rename 到正式路径；成功后保留旧文件作为回退备份；
/// 4. 外部目录不可用、不可写或迁移校验失败时，回退旧内部路径，保证 App 可用。
///
/// [internalDocumentsPath] 返回应用内部文档目录（当前为 `app_flutter/`）。
/// [externalFilesPath] 返回 app 专属外部文件根目录；非 Android 平台可传 `null`。
Future<LibraryDatabaseLocation> resolveLibraryDatabaseLocation({
  required FutureOr<String?> Function() internalDocumentsPath,
  FutureOr<String?> Function()? externalFilesPath,
  void Function(String message)? onWarning,
}) async {
  String? internalRoot;
  try {
    internalRoot = await internalDocumentsPath();
  } catch (_) {
    internalRoot = null;
  }
  final legacyInternalPath = (internalRoot == null || internalRoot.isEmpty)
      ? null
      : _joinPath(internalRoot, libraryDatabaseFileName);

  String? externalRoot;
  if (externalFilesPath != null) {
    try {
      externalRoot = await externalFilesPath();
    } catch (_) {
      externalRoot = null;
    }
  }

  String? externalIssue;
  if (externalRoot != null && externalRoot.isNotEmpty) {
    final externalDirPath = externalHiddenDatabaseDirectory(externalRoot);
    final targetPath = _joinPath(externalDirPath, libraryDatabaseFileName);
    try {
      final externalDir = Directory(externalDirPath);
      if (!await externalDir.exists()) {
        await externalDir.create(recursive: true);
      }
      await _verifyWritableDirectory(externalDir);

      final targetFile = File(targetPath);
      if (await targetFile.exists() && await targetFile.length() > 0) {
        // 已经迁移过或已在外部库正常使用：绝不覆盖新库，保证幂等。
        return LibraryDatabaseLocation(
          path: targetPath,
          kind: LibraryDatabaseLocationKind.externalDocumentsHidden,
          legacyInternalPath: legacyInternalPath,
        );
      }
      // 清理异常残留的 0 字节主库，避免 SQLite 打开空壳文件。
      if (await targetFile.exists()) {
        await _bestEffortDelete(targetFile);
      }

      final legacyFile = legacyInternalPath == null
          ? null
          : File(legacyInternalPath);
      final hasLegacy =
          legacyFile != null &&
          await legacyFile.exists() &&
          await legacyFile.length() > 0;

      if (!hasLegacy) {
        // 全新安装（或旧库为空）：直接使用外部隐藏目录，由 SQLite 初始化新库。
        return LibraryDatabaseLocation(
          path: targetPath,
          kind: LibraryDatabaseLocationKind.externalDocumentsHidden,
          legacyInternalPath: legacyInternalPath,
        );
      }

      await _migrateLegacyDatabase(
        legacyPath: legacyFile.path,
        targetDirectory: externalDirPath,
        targetPath: targetPath,
      );
      return LibraryDatabaseLocation(
        path: targetPath,
        kind: LibraryDatabaseLocationKind.migratedToExternalDocuments,
        legacyInternalPath: legacyInternalPath,
      );
    } catch (error) {
      externalIssue = '外部数据库目录不可用或迁移失败，回退内部目录: $error';
    }
  }

  if (legacyInternalPath == null) {
    throw StateError(
      '无法解析本地数据库目录：内部文档目录与外部文件目录均不可用',
    );
  }

  if (externalIssue != null) {
    onWarning?.call(externalIssue);
  }
  return LibraryDatabaseLocation(
    path: legacyInternalPath,
    kind: LibraryDatabaseLocationKind.internalFallback,
    warning: externalIssue,
  );
}

/// 把旧库安全迁移到 [targetPath]：检查点 -> 拷贝临时文件 -> 校验 -> 原子替换。
Future<void> _migrateLegacyDatabase({
  required String legacyPath,
  required String targetDirectory,
  required String targetPath,
}) async {
  final stagingPath = _joinPath(
    targetDirectory,
    '$libraryDatabaseFileName$libraryDatabaseMigratingSuffix',
  );
  try {
    // 清理上次异常中断残留的临时文件及其 sidecar。
    await _bestEffortDeleteDatabaseAndSidecars(stagingPath);

    // 1) 把旧库 WAL 中尚未落主文件的数据检查点写回主文件（保证数据完整）。
    _checkpointDatabase(legacyPath);

    // 2) 先复制到同目录临时文件，不直接影响正式库。
    await File(legacyPath).copy(stagingPath);

    // 3) 校验临时库可读且完整（PRAGMA integrity_check == ok）。
    if (!_isDatabaseHealthy(stagingPath)) {
      throw StateError('迁移库完整性校验失败');
    }

    // 4) 校验连接已关闭；清理临时库可能产生的 -wal/-shm，避免带到正式库。
    _checkpointDatabase(stagingPath);
    await _bestEffortDeleteSidecars(stagingPath);

    // 5) 同目录 rename 原子落地，避免出现半成品主库。
    final stagingFile = File(stagingPath);
    final targetFile = File(targetPath);
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
    await stagingFile.rename(targetPath);
  } catch (_) {
    await _bestEffortDeleteDatabaseAndSidecars(stagingPath);
    rethrow;
  }
}

/// 对指定 SQLite 文件执行 WAL checkpoint；非 WAL 模式为无害 no-op。
void _checkpointDatabase(String path) {
  final db = sqlite3.open(path);
  try {
    final rows = db.select('PRAGMA wal_checkpoint(TRUNCATE)');
    if (rows.isNotEmpty) {
      final busy = rows.first['busy'];
      if (busy is int && busy != 0) {
        throw StateError('SQLite WAL checkpoint 被占用');
      }
    }
  } finally {
    db.close();
  }
}

/// 打开数据库并执行 `PRAGMA integrity_check`，全部返回 ok 才算健康。
bool _isDatabaseHealthy(String path) {
  final db = sqlite3.open(path);
  try {
    final result = db.select('PRAGMA integrity_check');
    if (result.isEmpty) return false;
    return result.every((row) => row.values.length == 1 && row.values.first == 'ok');
  } finally {
    db.close();
  }
}

/// 通过写入一个探针文件确认目录真实可写（外部存储可能只读/被卸载）。
Future<void> _verifyWritableDirectory(Directory directory) async {
  final probe = File(_joinPath(directory.path, '.write_probe'));
  try {
    await probe.writeAsString('ok', flush: true);
  } finally {
    await _bestEffortDelete(probe);
  }
}

Future<void> _bestEffortDelete(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // 清理失败不阻塞主流程。
  }
}

Future<void> _bestEffortDeleteSidecars(String databasePath) async {
  for (final suffix in const ['-wal', '-shm', '-journal']) {
    await _bestEffortDelete(File('$databasePath$suffix'));
  }
}

Future<void> _bestEffortDeleteDatabaseAndSidecars(String databasePath) async {
  await _bestEffortDelete(File(databasePath));
  await _bestEffortDeleteSidecars(databasePath);
}

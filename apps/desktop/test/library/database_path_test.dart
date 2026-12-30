import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_database/hg_database.dart' show libraryDatabaseFileName;
import 'package:hg_desktop/src/database_path.dart';

void main() {
  late Directory tempRoot;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('hg_desktop_db_path');
  });

  tearDown(() async {
    if (await tempRoot.exists()) await tempRoot.delete(recursive: true);
  });

  test('databaseFileInDirectory 返回完整文件路径并自动创建缺失目录', () async {
    final dir = Directory('${tempRoot.path}/nested/app_support');
    expect(await dir.exists(), isFalse);

    final path = await databaseFileInDirectory(dir);

    expect(await dir.exists(), isTrue);
    expect(
      path,
      '${dir.path}${Platform.pathSeparator}$libraryDatabaseFileName',
    );
    expect(path.endsWith('.sqlite'), isTrue);
    // 关键：返回文件路径而不是目录，避免 sqlite 以目录为库文件打开。
    expect(FileSystemEntity.isDirectorySync(path), isFalse);
  });

  test('resolveDesktopDatabasePath 落盘到应用支持目录', () async {
    final support = Directory('${tempRoot.path}/support');

    final path = await resolveDesktopDatabasePath(
      supportDirectory: () async => support,
    );

    expect(
      path,
      '${support.path}${Platform.pathSeparator}$libraryDatabaseFileName',
    );
    expect(await support.exists(), isTrue);
  });

  test('resolveDesktopDatabasePath 在支持目录不可用时回退仍返回文件路径', () async {
    final fallback = Directory('${tempRoot.path}/fallback');

    final path = await resolveDesktopDatabasePath(
      supportDirectory: () async => throw StateError('support unavailable'),
      fallbackDirectory: () async => fallback,
    );

    expect(
      path,
      '${fallback.path}${Platform.pathSeparator}$libraryDatabaseFileName',
    );
    expect(await fallback.exists(), isTrue);
    expect(FileSystemEntity.isDirectorySync(path), isFalse);
  });
}

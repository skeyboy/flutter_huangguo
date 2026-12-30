import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_database/hg_database.dart';

void main() {
  test('driftDatabase 以完整文件路径打开主库并完成建表', () async {
    final temp = await Directory.systemTemp.createTemp('hg_drift_file_path');
    addTearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });
    final filePath = '${temp.path}${Platform.pathSeparator}hg_library.sqlite';

    final db = AppDatabase(
      driftDatabase(
        name: 'hg_library',
        native: DriftNativeOptions(
          databasePath: () async => filePath,
          tempDirectoryPath: () async => temp.path,
        ),
      ),
    );
    addTearDown(db.close);

    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final names = rows.map((row) => row.read<String>('name')).toSet();

    expect(
      names,
      containsAll(<String>[
        'app_accounts',
        'video_resources',
        'watch_histories',
        'collects',
        'likes',
        'follows',
        'sync_queue',
      ]),
    );
    expect(FileSystemEntity.isFileSync(filePath), isTrue);
  });

  test('把目录传给 databasePath 会以 SqliteException 失败（回归锚点）', () async {
    final temp = await Directory.systemTemp.createTemp('hg_drift_dir_path');
    addTearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });
    final dir = Directory('${temp.path}${Platform.pathSeparator}docs')
      ..createSync(recursive: true);

    final db = AppDatabase(
      driftDatabase(
        name: 'hg_library',
        native: DriftNativeOptions(
          databasePath: () async => dir.path,
          tempDirectoryPath: () async => temp.path,
        ),
      ),
    );
    addTearDown(db.close);

    // drift 会把原生异常包成 DriftRemoteException，消息中保留 SqliteException(14)。
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(
        predicate(
          (error) => error.toString().contains('SqliteException(14)'),
          '包含 SqliteException(14) 的异常',
        ),
      ),
    );
  });
}

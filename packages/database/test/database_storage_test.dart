import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_database/hg_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _createLegacyLibraryViaDrift(Directory internalDir) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final executor = NativeDatabase(
    File('${internalDir.path}/$libraryDatabaseFileName'),
  );
  final db = AppDatabase(executor);
  final repo = LocalLibraryRepository(db, prefs);
  await repo.recordHistory(
    videoId: 'v_old',
    ep: 3,
    positionMs: 4200,
    title: '旧版历史',
    cover: '/cover/old.png',
    episodeCount: 12,
  );
  await repo.setCollected(
    videoId: 'v_old',
    value: true,
    ep: 3,
    title: '旧版历史',
  );
  await repo.dispose();
  await executor.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late Directory internalDir;
  late Directory externalFilesRoot;
  late Directory externalHiddenDir;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('hg_db_storage_');
    internalDir = Directory('${root.path}/internal_docs')..createSync();
    externalFilesRoot = Directory('${root.path}/android_files')..createSync();
    externalHiddenDir = Directory(
      externalHiddenDatabaseDirectory(externalFilesRoot.path),
    );
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('隐藏目录与路径：Documents/.huangguo 且主库文件名保持 hg_library.sqlite', () {
    const releaseRoot =
        '/storage/emulated/0/Android/data/com.huangguo.hg_app/files';
    const debugRoot =
        '/storage/emulated/0/Android/data/com.huangguo.hg_app.debug/files';
    expect(
      externalHiddenDatabaseDirectory(releaseRoot),
      '$releaseRoot/Documents/.huangguo',
    );
    expect(
      externalHiddenDatabasePath(releaseRoot),
      '$releaseRoot/Documents/.huangguo/hg_library.sqlite',
    );
    expect(
      externalHiddenDatabasePath(debugRoot),
      '$debugRoot/Documents/.huangguo/hg_library.sqlite',
    );
    expect(
      externalHiddenDatabaseDirectory(releaseRoot),
      isNot(externalHiddenDatabaseDirectory(debugRoot)),
    );
  });

  test('全新安装：旧库不存在时直接在外部隐藏目录建库', () async {
    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(location.kind, LibraryDatabaseLocationKind.externalDocumentsHidden);
    expect(
      location.path,
      '${externalHiddenDir.path}/$libraryDatabaseFileName',
    );
    expect(location.isExternal, isTrue);
    expect(await externalHiddenDir.exists(), isTrue);
    expect(await File(location.path).exists(), isFalse);
    expect(
      await File('${internalDir.path}/$libraryDatabaseFileName').exists(),
      isFalse,
    );
  });

  test('首次迁移：旧库数据/版本完整落到外部隐藏目录，旧库保留', () async {
    await _createLegacyLibraryViaDrift(internalDir);
    final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';
    expect(await File(legacyPath).exists(), isTrue);

    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      location.kind,
      LibraryDatabaseLocationKind.migratedToExternalDocuments,
    );
    expect(location.path, '${externalHiddenDir.path}/$libraryDatabaseFileName');
    expect(await File(location.path).exists(), isTrue);
    expect(await File(location.path).length(), greaterThan(0));
    // 旧库保留作回退备份，未被删除或改写。
    expect(await File(legacyPath).exists(), isTrue);
    expect(await File(location.legacyInternalPath!).exists(), isTrue);

    final db = sqlite.sqlite3.open(location.path, mode: sqlite.OpenMode.readOnly);
    try {
      expect(
        db.select('PRAGMA user_version').single['user_version'],
        3,
      );
      final rows = db.select(
        'SELECT v.title, h.last_ep, h.position_ms FROM watch_histories h '
        'JOIN video_resources v ON v.video_id = h.video_id',
      );
      expect(rows.length, 1);
      expect(rows.single['title'], '旧版历史');
      expect(rows.single['last_ep'], 3);
      expect(rows.single['position_ms'], 4200);
      expect(
        db.select('SELECT COUNT(*) AS c FROM collects').single['c'],
        1,
      );
      expect(
        db.select('PRAGMA integrity_check').single.values.first,
        'ok',
      );
    } finally {
      db.close();
    }
    // 临时文件与临时 sidecar 不应残留。
    expect(
      File(
        '${externalHiddenDir.path}/$libraryDatabaseFileName.migrating',
      ).existsSync(),
      isFalse,
    );
  });

  test('幂等：新库已存在时不再用旧库覆盖；两者都在时优先新库', () async {
    await _createLegacyLibraryViaDrift(internalDir);
    final first = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      first.kind,
      LibraryDatabaseLocationKind.migratedToExternalDocuments,
    );

    // 模拟迁移后 App 在新库写入的新数据。
    final db = sqlite.sqlite3.open(first.path);
    db.execute("UPDATE video_resources SET title = '迁移后新标题'");
    db.close();

    final second = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      second.kind,
      LibraryDatabaseLocationKind.externalDocumentsHidden,
    );
    expect(second.path, first.path);
    final verify = sqlite.sqlite3.open(first.path, mode: sqlite.OpenMode.readOnly);
    try {
      expect(
        verify.select('SELECT title FROM video_resources').single['title'],
        '迁移后新标题',
      );
    } finally {
      verify.close();
    }
  });

  test('WAL 中未 checkpoint 的数据在迁移后仍保留', () async {
    // 模拟进程被杀时旧库主文件 + 非空 -wal 的状态。
    final sourceDir = Directory('${root.path}/wal_source')..createSync();
    final sourcePath = '${sourceDir.path}/source.sqlite';
    final live = sqlite.sqlite3.open(sourcePath);
    try {
      live.execute('PRAGMA journal_mode = WAL');
      live.execute('PRAGMA wal_autocheckpoint = 0');
      live.execute('CREATE TABLE notes (id INTEGER PRIMARY KEY, body TEXT)');
      live.execute("INSERT INTO notes (body) VALUES ('wal_only_row')");

      final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';
      File(sourcePath).copySync(legacyPath);
      for (final suffix in const ['-wal', '-shm']) {
        final sidecar = File('$sourcePath$suffix');
        if (sidecar.existsSync()) sidecar.copySync('$legacyPath$suffix');
      }
      expect(File('$legacyPath-wal').existsSync(), isTrue);
      expect(File('$legacyPath-wal').lengthSync(), greaterThan(0));
    } finally {
      live.close();
    }

    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      location.kind,
      LibraryDatabaseLocationKind.migratedToExternalDocuments,
    );
    final migrated = sqlite.sqlite3.open(location.path, mode: sqlite.OpenMode.readOnly);
    try {
      final rows = migrated.select('SELECT body FROM notes');
      expect(rows.map((r) => r['body']), ['wal_only_row']);
    } finally {
      migrated.close();
    }
  });

  test('外部目录不可用（返回 null/抛异常）时回退内部旧路径', () async {
    await _createLegacyLibraryViaDrift(internalDir);
    final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';

    final nullRes = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => null,
    );
    expect(nullRes.kind, LibraryDatabaseLocationKind.internalFallback);
    expect(nullRes.path, legacyPath);
    expect(nullRes.isExternal, isFalse);

    final throwing = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => throw StateError('external storage unmounted'),
    );
    expect(throwing.kind, LibraryDatabaseLocationKind.internalFallback);
    expect(throwing.path, legacyPath);
    expect(await externalHiddenDir.exists(), isFalse);
  });

  test('外部目录无法创建/写入时回退内部目录', () async {
    await _createLegacyLibraryViaDrift(internalDir);
    final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';
    final blocker = File('${root.path}/not_a_directory')..writeAsStringSync('x');

    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      // 外部根是普通文件，创建其下目录必然失败。
      externalFilesPath: () => blocker.path,
    );
    expect(location.kind, LibraryDatabaseLocationKind.internalFallback);
    expect(location.path, legacyPath);
    expect(location.warning, isNotNull);
  });

  test('旧库损坏导致迁移校验失败：回退旧路径且不产生半成品新库', () async {
    final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';
    File(legacyPath).writeAsStringSync('this is definitely not sqlite');
    final warnings = <String>[];

    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
      onWarning: warnings.add,
    );
    expect(location.kind, LibraryDatabaseLocationKind.internalFallback);
    expect(location.path, legacyPath);
    expect(location.warning, isNotNull);
    expect(warnings, isNotEmpty);
    expect(
      File('${externalHiddenDir.path}/$libraryDatabaseFileName').existsSync(),
      isFalse,
    );
    expect(
      File(
        '${externalHiddenDir.path}/$libraryDatabaseFileName.migrating',
      ).existsSync(),
      isFalse,
    );
    expect(File(legacyPath).readAsStringSync(), 'this is definitely not sqlite');
  });

  test('旧库为空或目标库为 0 字节残file时按无有效旧库处理', () async {
    final legacyPath = '${internalDir.path}/$libraryDatabaseFileName';
    File(legacyPath).writeAsBytesSync(const []);

    final freshLocation = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      freshLocation.kind,
      LibraryDatabaseLocationKind.externalDocumentsHidden,
    );

    // 目标 0 字节残file + 有效旧库：应清理残file并重新迁移成功。
    final targetPath =
        '${externalHiddenDir.path}/$libraryDatabaseFileName';
    File(targetPath).writeAsBytesSync(const []);
    await _createLegacyLibraryViaDrift(internalDir);
    final retried = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    expect(
      retried.kind,
      LibraryDatabaseLocationKind.migratedToExternalDocuments,
    );
    expect(await File(targetPath).length(), greaterThan(0));
  });

  test('外部与内部目录都不可解析时抛出 StateError', () async {
    expect(
      () => resolveLibraryDatabaseLocation(
        internalDocumentsPath: () => null,
        externalFilesPath: () => null,
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('drift 使用迁移后的外部库可继续读写', () async {
    await _createLegacyLibraryViaDrift(internalDir);
    final location = await resolveLibraryDatabaseLocation(
      internalDocumentsPath: () => internalDir.path,
      externalFilesPath: () => externalFilesRoot.path,
    );
    final executor = NativeDatabase(File(location.path));
    final db = AppDatabase(executor);
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalLibraryRepository(db, prefs);
    await repo.recordHistory(
      videoId: 'v_new',
      ep: 1,
      title: '迁移后新写',
    );
    final history = await repo.watchHistory().first;
    expect(history.map((e) => e.targetId), containsAll(['v_old', 'v_new']));
    await repo.dispose();
    await executor.close();
  });
}

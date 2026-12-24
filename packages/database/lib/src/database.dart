import 'package:drift/drift.dart';

import 'tables.dart';

part 'database.g.dart';

/// 本地影视互动数据库（SQLite / drift）。
@DriftDatabase(
  tables: [
    AppAccounts,
    VideoResources,
    AuthorResources,
    WatchHistories,
    Collects,
    Likes,
    Follows,
    SyncQueue,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // 按目标版本阶梯迁移，后续版本在此追加分支
      switch (to) {
        case >= 2:
          if (from < 2) {
            await m.createTable(syncQueue);
          }
      }
    },
  );
}

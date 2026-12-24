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
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // 按目标版本阶梯迁移，支持 v1 -> v3 连续升级
      if (to >= 2 && from < 2) {
        await m.createTable(syncQueue);
      }
      if (to >= 3 && from < 3) {
        await m.addColumn(videoResources, videoResources.tags);
        await m.addColumn(watchHistories, watchHistories.finished);
        // 旧数据回填：最后观看集数已达到总集数的历史记为已看完
        await customStatement('''
          UPDATE watch_histories
          SET finished = 1
          WHERE EXISTS (
            SELECT 1 FROM video_resources
            WHERE video_resources.video_id = watch_histories.video_id
              AND video_resources.episode_count > 0
              AND watch_histories.last_ep >= video_resources.episode_count
          )
        ''');
      }
    },
  );
}

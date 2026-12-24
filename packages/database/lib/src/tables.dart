import 'package:drift/drift.dart';

/// 匿名 / 已绑定账号。匿名账号在首次登录绑定后标记为 merged。
class AppAccounts extends Table {
  TextColumn get uid => text()();
  BoolColumn get isAnonymous => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer()();
  IntColumn get mergedAt => integer().nullable()();
  TextColumn get mergedInto => text().nullable()();

  @override
  Set<Column> get primaryKey => {uid};
}

/// 影视资源快照，供历史 / 收藏 / 点赞关联展示。
class VideoResources extends Table {
  TextColumn get videoId => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get cover => text().withDefault(const Constant(''))();
  RealColumn get score => real().withDefault(const Constant(0))();
  IntColumn get episodeCount => integer().withDefault(const Constant(0))();
  TextColumn get categoryName => text().nullable()();

  /// 内容标签，JSON 编码的 List<String>。
  TextColumn get tags => text().withDefault(const Constant(''))();
  IntColumn get authorId => integer().nullable()();
  TextColumn get authorName => text().nullable()();
  TextColumn get authorAvatar => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {videoId};
}

/// 作者资源快照，供关注列表关联展示。
class AuthorResources extends Table {
  IntColumn get authorId => integer()();
  TextColumn get nickname => text().withDefault(const Constant(''))();
  TextColumn get avatar => text().withDefault(const Constant(''))();
  TextColumn get avatarColor => text().nullable()();
  TextColumn get sign => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {authorId};
}

/// 观看历史：按 (accountUid, videoId) 唯一，记录最后观看集数与进度。
class WatchHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountUid =>
      text().references(AppAccounts, #uid, onDelete: KeyAction.cascade)();
  TextColumn get videoId => text().references(
    VideoResources,
    #videoId,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get lastEp => integer().withDefault(const Constant(1))();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get syncState => integer().withDefault(const Constant(0))();

  /// 是否已看完当前作品（显式标记，迁移时按集数回填）。
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
  IntColumn get watchedAt => integer()();
  IntColumn get createdAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {accountUid, videoId},
  ];
}

/// 收藏。
class Collects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountUid =>
      text().references(AppAccounts, #uid, onDelete: KeyAction.cascade)();
  TextColumn get videoId => text().references(
    VideoResources,
    #videoId,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get ep => integer().withDefault(const Constant(0))();
  IntColumn get syncState => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {accountUid, videoId},
  ];
}

/// 点赞。
class Likes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountUid =>
      text().references(AppAccounts, #uid, onDelete: KeyAction.cascade)();
  TextColumn get videoId => text().references(
    VideoResources,
    #videoId,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get syncState => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {accountUid, videoId},
  ];
}

/// 关注作者。
class Follows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountUid =>
      text().references(AppAccounts, #uid, onDelete: KeyAction.cascade)();
  IntColumn get authorId => integer().references(
    AuthorResources,
    #authorId,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get syncState => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {accountUid, authorId},
  ];
}

/// 待同步写操作队列（离线缓冲）。
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get accountUid =>
      text().references(AppAccounts, #uid, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  TextColumn get targetId => text()();
  TextColumn get op => text()();
  IntColumn get ep => integer().withDefault(const Constant(0))();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
}

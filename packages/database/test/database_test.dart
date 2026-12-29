import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_database/src/database.dart'
    show
        AppAccountsCompanion,
        CollectsCompanion,
        VideoResourcesCompanion,
        WatchHistoriesCompanion;
import 'package:shared_preferences/shared_preferences.dart';

class _Harness {
  late AppDatabase db;
  late LocalLibraryRepository repo;
  NativeDatabase? _executor;

  Future<void> init() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    _executor = NativeDatabase.memory();
    db = AppDatabase(_executor!);
    repo = LocalLibraryRepository(db, prefs);
    // 触发 beforeOpen / onCreate
    await db.select(db.appAccounts).get();
  }

  Future<void> close() async {
    await _executor?.close();
  }
}

/// 按历史版本的真实 DDL 建表（不含后续版本新增的列）。
Future<void> _createLegacySchema(
  AppDatabase db, {
  required bool withSyncQueue,
}) async {
  const statements = [
    'CREATE TABLE app_accounts (uid TEXT NOT NULL PRIMARY KEY, '
        'is_anonymous INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, '
        'merged_at INTEGER NULL, merged_into TEXT NULL)',
    'CREATE TABLE video_resources (video_id TEXT NOT NULL PRIMARY KEY, '
        "title TEXT NOT NULL DEFAULT '', cover TEXT NOT NULL DEFAULT '', "
        'score REAL NOT NULL DEFAULT 0, episode_count INTEGER NOT NULL DEFAULT 0, '
        'category_name TEXT NULL, author_id INTEGER NULL, '
        'author_name TEXT NULL, author_avatar TEXT NULL, updated_at INTEGER NOT NULL)',
    'CREATE TABLE author_resources (author_id INTEGER NOT NULL PRIMARY KEY, '
        "nickname TEXT NOT NULL DEFAULT '', avatar TEXT NOT NULL DEFAULT '', "
        'avatar_color TEXT NULL, sign TEXT NULL, updated_at INTEGER NOT NULL)',
    'CREATE TABLE watch_histories (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'account_uid TEXT NOT NULL REFERENCES app_accounts(uid) ON DELETE CASCADE, '
        'video_id TEXT NOT NULL REFERENCES video_resources(video_id) ON DELETE CASCADE, '
        'last_ep INTEGER NOT NULL DEFAULT 1, position_ms INTEGER NOT NULL DEFAULT 0, '
        'sync_state INTEGER NOT NULL DEFAULT 0, watched_at INTEGER NOT NULL, '
        'created_at INTEGER NOT NULL, UNIQUE(account_uid, video_id))',
    'CREATE TABLE collects (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'account_uid TEXT NOT NULL REFERENCES app_accounts(uid) ON DELETE CASCADE, '
        'video_id TEXT NOT NULL REFERENCES video_resources(video_id) ON DELETE CASCADE, '
        'ep INTEGER NOT NULL DEFAULT 0, sync_state INTEGER NOT NULL DEFAULT 0, '
        'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
        'UNIQUE(account_uid, video_id))',
    'CREATE TABLE likes (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'account_uid TEXT NOT NULL REFERENCES app_accounts(uid) ON DELETE CASCADE, '
        'video_id TEXT NOT NULL REFERENCES video_resources(video_id) ON DELETE CASCADE, '
        'sync_state INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, '
        'updated_at INTEGER NOT NULL, UNIQUE(account_uid, video_id))',
    'CREATE TABLE follows (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'account_uid TEXT NOT NULL REFERENCES app_accounts(uid) ON DELETE CASCADE, '
        'author_id INTEGER NOT NULL REFERENCES author_resources(author_id) ON DELETE CASCADE, '
        'sync_state INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, '
        'updated_at INTEGER NOT NULL, UNIQUE(account_uid, author_id))',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
  if (withSyncQueue) {
    await db.customStatement(
      'CREATE TABLE sync_queue (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      'account_uid TEXT NOT NULL REFERENCES app_accounts(uid) ON DELETE CASCADE, '
      'kind TEXT NOT NULL, target_id TEXT NOT NULL, op TEXT NOT NULL, '
      'ep INTEGER NOT NULL DEFAULT 0, position_ms INTEGER NOT NULL DEFAULT 0, '
      'created_at INTEGER NOT NULL, synced INTEGER NOT NULL DEFAULT 0)',
    );
  }
}

class _V1Database extends AppDatabase {
  _V1Database(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await _createLegacySchema(this, withSyncQueue: false);
    },
  );
}

/// 模拟 v2 旧库（没有 tags / finished 列），用于验证 v2 -> v3 迁移与回填。
class _V2Database extends AppDatabase {
  _V2Database(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await _createLegacySchema(this, withSyncQueue: true);
    },
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Harness h;

  setUp(() async {
    h = _Harness();
    await h.init();
  });

  tearDown(() async {
    await h.close();
  });

  test('匿名账号创建幂等且持久化在 SharedPreferences', () async {
    expect(await h.repo.isAnonymous(), isTrue);
    final first = await h.repo.ensureAnonymousAccount();
    expect(first, startsWith('anon_'));
    expect(await h.repo.activeUid(), first);
    expect(await h.repo.ensureAnonymousAccount(), first);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LocalLibraryRepository.activeUidKey), first);
  });

  test('历史/收藏/点赞/关注增删改与 watch 查询', () async {
    await h.repo.recordHistory(
      videoId: 'v1',
      ep: 3,
      positionMs: 12000,
      title: '都市短剧',
      cover: '/cover/v1.png',
      score: 8.5,
      episodeCount: 12,
      categoryName: '都市',
    );
    await h.repo.setCollected(
      videoId: 'v1',
      value: true,
      ep: 3,
      title: '都市短剧',
      cover: '/cover/v1.png',
      score: 8.5,
      episodeCount: 12,
    );
    await h.repo.setLiked(
      videoId: 'v2',
      value: true,
      title: '古装',
      score: 9.0,
      episodeCount: 20,
    );
    await h.repo.setFollowed(
      authorId: 42,
      value: true,
      nickname: '阿黄',
      avatar: '/avatar/42.png',
      avatarColor: '#FF5500',
      sign: '每天更新',
    );

    final history = await h.repo.watchHistory().first;
    expect(history.length, 1);
    expect(history.first.kind, LibraryKind.history);
    expect(history.first.targetId, 'v1');
    expect(history.first.title, '都市短剧');
    expect(history.first.cover, '/cover/v1.png');
    expect(history.first.subtitle, '看到第3集 · 都市');
    expect(history.first.ep, 3);
    expect(history.first.score, 8.5);
    expect(history.first.syncState, 0);

    final collects = await h.repo.watchCollects().first;
    expect(collects.length, 1);
    expect(collects.first.subtitle, '12集 · 评分 8.5');
    expect(collects.first.ep, 3);

    final likes = await h.repo.watchLikes().first;
    expect(likes.length, 1);
    expect(likes.first.targetId, 'v2');
    expect(likes.first.subtitle, '20集 · 评分 9');

    final follows = await h.repo.watchFollows().first;
    expect(follows.length, 1);
    expect(follows.first.targetId, '42');
    expect(follows.first.title, '阿黄');
    expect(follows.first.subtitle, '每天更新');
    expect(follows.first.avatarColor, '#FF5500');

    expect(await h.repo.countOf(LibraryKind.history), 1);
    expect(await h.repo.countOf(LibraryKind.collect), 1);
    expect(await h.repo.countOf(LibraryKind.like), 1);
    expect(await h.repo.countOf(LibraryKind.follow), 1);

    await h.repo.removeHistory('v1');
    await h.repo.setCollected(videoId: 'v1', value: false);
    await h.repo.setLiked(videoId: 'v2', value: false);
    await h.repo.setFollowed(authorId: 42, value: false);
    expect(await h.repo.countOf(LibraryKind.history), 0);
    expect(await h.repo.countOf(LibraryKind.collect), 0);
    expect(await h.repo.countOf(LibraryKind.like), 0);
    expect(await h.repo.countOf(LibraryKind.follow), 0);
  });

  test('pendingMutations 与 markSynced', () async {
    await h.repo.recordHistory(videoId: 'v1', ep: 2);
    await h.repo.setCollected(
      videoId: 'v1',
      value: true,
      ep: 2,
      enqueue: false,
    );
    await h.repo.setLiked(videoId: 'v3', value: true, synced: true);
    await h.repo.setFollowed(authorId: 9, value: true);
    await h.repo.setFollowed(authorId: 9, value: false);

    final pending = await h.repo.pendingMutations();
    expect(pending.length, 3);
    expect(pending.map((m) => m.kind), [
      LibraryKind.history,
      LibraryKind.follow,
      LibraryKind.follow,
    ]);
    expect(pending.first.op, 'set');
    expect(pending.first.ep, 2);
    expect(pending.last.op, 'delete');
    expect(pending.last.targetId, '9');

    await h.repo.markSynced(pending.first.id);
    expect((await h.repo.pendingMutations()).length, 2);
    expect((await h.db.select(h.db.syncQueue).get()).length, 4);
  });

  test('bindAccount 合并匿名数据到远端账号（较新者胜）并迁移队列', () async {
    final anonUid = await h.repo.ensureAnonymousAccount();
    await h.repo.recordHistory(
      videoId: 'v1',
      ep: 5,
      title: '旧匿名',
      synced: true,
    );
    await h.repo.recordHistory(
      videoId: 'v2',
      ep: 1,
      title: '仅匿名',
      synced: true,
    );
    await h.repo.setCollected(videoId: 'v1', value: true, synced: true);
    await h.repo.setLiked(videoId: 'v2', value: true, synced: true);
    await h.repo.setFollowed(
      authorId: 7,
      value: true,
      sign: '匿名签名',
      synced: true,
    );
    expect((await h.repo.pendingMutations()).length, 0);

    // 在远端账号下预置同 key 但更晚的记录
    const remoteUid = 'u_remote_1';
    final now = DateTime.now().millisecondsSinceEpoch + 10000;
    await h.db
        .into(h.db.appAccounts)
        .insert(
          AppAccountsCompanion(
            uid: Value(remoteUid),
            isAnonymous: Value(false),
            createdAt: Value(now),
          ),
        );
    await h.db
        .into(h.db.videoResources)
        .insertOnConflictUpdate(
          VideoResourcesCompanion(
            videoId: Value('v1'),
            title: Value('远端新版'),
            updatedAt: Value(now),
          ),
        );
    await h.db
        .into(h.db.watchHistories)
        .insert(
          WatchHistoriesCompanion(
            accountUid: Value(remoteUid),
            videoId: Value('v1'),
            lastEp: Value(9),
            syncState: Value(1),
            watchedAt: Value(now),
            createdAt: Value(now),
          ),
        );
    await h.db
        .into(h.db.collects)
        .insert(
          CollectsCompanion(
            accountUid: Value(remoteUid),
            videoId: Value('v1'),
            syncState: Value(1),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    // 匿名产生一条尚未同步的队列
    await h.repo.setLiked(videoId: 'v3', value: true);

    await h.repo.bindAccount(remoteUid);

    expect(await h.repo.activeUid(), remoteUid);
    expect(await h.repo.isAnonymous(), isFalse);
    final history = await h.repo.watchHistory().first;
    expect(history.map((e) => e.targetId).toSet(), {'v1', 'v2'});
    expect(history.firstWhere((e) => e.targetId == 'v1').ep, 9);
    expect(history.firstWhere((e) => e.targetId == 'v2').ep, 1);
    expect(await h.repo.countOf(LibraryKind.collect), 1);
    expect(await h.repo.countOf(LibraryKind.like), 2);
    expect(await h.repo.countOf(LibraryKind.follow), 1);

    final pending = await h.repo.pendingMutations();
    expect(pending.length, 1);
    expect(pending.first.targetId, 'v3');

    final anonRow = await (h.db.select(
      h.db.appAccounts,
    )..where((t) => t.uid.equals(anonUid))).getSingle();
    expect(anonRow.mergedInto, remoteUid);
    expect(anonRow.mergedAt != null, isTrue);

    // 回退匿名账号：仅解除远端绑定，本机 SQLite 数据保留且仍可展示
    await h.repo.unbindAccount();
    expect(await h.repo.isAnonymous(), isTrue);
    expect(await h.repo.activeUid(), isNot(remoteUid));
    expect(await h.repo.countOf(LibraryKind.history), 2);
    expect(await h.repo.countOf(LibraryKind.collect), 1);
    expect(await h.repo.countOf(LibraryKind.like), 2);
    expect(await h.repo.countOf(LibraryKind.follow), 1);
    expect((await h.repo.pendingMutations()).length, 1);
  });

  test('历史 finished 显式写入、推断与不被普通进度覆盖', () async {
    await h.repo.recordHistory(
      videoId: 'v_finish',
      ep: 2,
      episodeCount: 10,
      categoryName: '10',
      tags: const ['逆袭', '甜宠'],
      title: '测试剧',
      finished: false,
    );
    var history = await h.repo.watchHistory().first;
    expect(history.single.finished, isFalse);
    expect(history.single.category, '10');
    expect(history.single.tags, ['逆袭', '甜宠']);

    // 显式完成
    await h.repo.recordHistory(
      videoId: 'v_finish',
      ep: 10,
      episodeCount: 10,
      finished: true,
    );
    history = await h.repo.watchHistory().first;
    expect(history.single.finished, isTrue);
    expect(history.single.ep, 10);

    // 后续普通进度写入（finished: false）不应把已看完覆盖回 false
    await h.repo.recordHistory(
      videoId: 'v_finish',
      ep: 1,
      positionMs: 1500,
      episodeCount: 10,
      finished: false,
    );
    history = await h.repo.watchHistory().first;
    expect(history.single.finished, isTrue);
    expect(history.single.ep, 1);

    // finished 为 null 时按 ep >= episodeCount 推断
    await h.repo.recordHistory(
      videoId: 'v_infer',
      ep: 5,
      episodeCount: 5,
      categoryName: '20',
    );
    history = await h.repo.watchHistory().first;
    expect(history.firstWhere((e) => e.targetId == 'v_infer').finished, isTrue);
  });

  test('收藏/点赞持久化分类与标签，空标签不覆盖旧值', () async {
    await h.repo.setCollected(
      videoId: 'v_col',
      value: true,
      categoryName: '30',
      tags: const ['悬疑', '反转'],
      title: '收藏剧',
    );
    await h.repo.setLiked(
      videoId: 'v_like',
      value: true,
      categoryName: '40',
      tags: const ['喜剧'],
      title: '点赞剧',
    );
    final collects = await h.repo.watchCollects().first;
    expect(collects.single.category, '30');
    expect(collects.single.tags, ['悬疑', '反转']);
    final likes = await h.repo.watchLikes().first;
    expect(likes.single.category, '40');
    expect(likes.single.tags, ['喜剧']);

    // 再次写入不携带 tags 时保留旧标签
    await h.repo.setCollected(videoId: 'v_col', value: true, ep: 3);
    expect((await h.repo.watchCollects().first).single.tags, ['悬疑', '反转']);
  });

  test('schemaVersion 3 的 onUpgrade 可从 v2 迁移并回填已看完历史', () async {
    final dir = await Directory.systemTemp.createTemp('hg_db_v3_');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final file = File('${dir.path}/hg_v2.sqlite');

    final v2Executor = NativeDatabase(file);
    final v2 = _V2Database(v2Executor);
    await v2.select(v2.appAccounts).get();
    await v2
        .into(v2.appAccounts)
        .insert(
          AppAccountsCompanion(
            uid: Value('anon_v2'),
            isAnonymous: Value(true),
            createdAt: Value(1),
          ),
        );
    await v2
        .into(v2.videoResources)
        .insert(
          VideoResourcesCompanion(
            videoId: Value('v_old_done'),
            title: Value('已完结'),
            episodeCount: Value(12),
            updatedAt: Value(1),
          ),
        );
    await v2
        .into(v2.videoResources)
        .insert(
          VideoResourcesCompanion(
            videoId: Value('v_old_partial'),
            title: Value('未完结'),
            episodeCount: Value(12),
            updatedAt: Value(1),
          ),
        );
    await v2
        .into(v2.watchHistories)
        .insert(
          WatchHistoriesCompanion(
            accountUid: Value('anon_v2'),
            videoId: Value('v_old_done'),
            lastEp: Value(12),
            watchedAt: Value(100),
            createdAt: Value(100),
          ),
        );
    await v2
        .into(v2.watchHistories)
        .insert(
          WatchHistoriesCompanion(
            accountUid: Value('anon_v2'),
            videoId: Value('v_old_partial'),
            lastEp: Value(3),
            watchedAt: Value(101),
            createdAt: Value(101),
          ),
        );
    await v2.close();

    final v3Executor = NativeDatabase(file);
    final v3 = AppDatabase(v3Executor);
    addTearDown(() async => v3Executor.close());
    // 触发 onUpgrade: 2 -> 3
    final rows = await v3.select(v3.watchHistories).get();
    expect(rows.length, 2);
    expect(rows.firstWhere((r) => r.videoId == 'v_old_done').finished, isTrue);
    expect(
      rows.firstWhere((r) => r.videoId == 'v_old_partial').finished,
      isFalse,
    );
    final videos = await v3.select(v3.videoResources).get();
    expect(videos.every((v) => v.tags == ''), isTrue);
    final version = await v3.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
  });

  test('schemaVersion 3 的 onUpgrade 可从 v1 迁移并启用外键', () async {
    final dir = await Directory.systemTemp.createTemp('hg_db_migration_');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final file = File('${dir.path}/hg_test.sqlite');

    final v1Executor = NativeDatabase(file);
    final v1 = _V1Database(v1Executor);
    await v1.select(v1.appAccounts).get();
    await v1
        .into(v1.appAccounts)
        .insert(
          AppAccountsCompanion(
            uid: Value('anon_old'),
            isAnonymous: Value(true),
            createdAt: Value(1),
          ),
        );
    await v1.close();

    final v2Executor = NativeDatabase(file);
    final v2 = AppDatabase(v2Executor);
    addTearDown(() async => v2Executor.close());
    // 首次查询触发 onUpgrade: 1 -> 3（创建 sync_queue、新增 tags / finished 列）
    final rows = await v2.select(v2.syncQueue).get();
    expect(rows, isEmpty);
    final historyColumns =
        await v2.customSelect('PRAGMA table_info(watch_histories)').get();
    expect(
      historyColumns.map((r) => r.read<String>('name')),
      contains('finished'),
    );
    final videoColumns =
        await v2.customSelect('PRAGMA table_info(video_resources)').get();
    expect(videoColumns.map((r) => r.read<String>('name')), contains('tags'));
    final version = await v2.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);

    // 外键约束已启用：引用不存在的资源应报错
    await expectLater(
      () async => await v2.customStatement(
        'INSERT INTO watch_histories (account_uid, video_id, last_ep, sync_state, watched_at, created_at) '
        "VALUES ('anon_old', 'missing_video', 1, 0, 1, 1)",
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('configureDatabaseDependencies 注册 AppDatabase 与仓储', () async {
    final getIt = GetIt.asNewInstance();
    await configureDatabaseDependencies(getIt);
    expect(getIt.isRegistered<AppDatabase>(), isTrue);
    expect(getIt.isRegistered<LocalLibraryRepository>(), isTrue);
    expect(getIt<LocalLibraryRepository>(), isA<LocalLibraryRepository>());
    await getIt.reset();
  });
}

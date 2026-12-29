import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_database/hg_database.dart';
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
    await db.select(db.appAccounts).get();
  }

  Future<void> close() async {
    await repo.dispose();
    await _executor?.close();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Harness h;

  setUp(() async {
    h = _Harness();
    await h.init();
  });

  tearDown(() => h.close());

  Future<void> pump() =>
      Future<void>.delayed(const Duration(milliseconds: 60));

  test('活跃账号切换后 watch 流自动跟随新账号（不会留下旧账号空列表）', () async {
    final emissions = <List<LibraryItem>>[];
    final subscription = h.repo.watchHistory().listen(emissions.add);
    addTearDown(subscription.cancel);

    await h.repo.recordHistory(videoId: 'v1', ep: 2, title: '匿名历史');
    await pump();
    expect(emissions.last.map((e) => e.targetId), ['v1']);

    await h.repo.bindAccount('remote_99');
    await pump();
    // 数据库仍有 1 条已迁移到 remote_99 的历史；旧订阅必须跟随新 uid
    expect(await h.repo.countOf(LibraryKind.history), 1);
    expect(emissions.last.map((e) => e.targetId), ['v1']);

    await h.repo.recordHistory(videoId: 'v2', ep: 1, title: '远端历史');
    await pump();
    expect(emissions.last.map((e) => e.targetId), containsAll(['v1', 'v2']));
  });

  test('退出登录回退匿名账号后本地 SQLite 数据仍保留，四类 watch 流继续展示', () async {
    await h.repo.recordHistory(videoId: 'v1', ep: 1, title: '历史');
    await h.repo.setCollected(videoId: 'v1', value: true);
    await h.repo.setLiked(videoId: 'v1', value: true);
    await h.repo.setFollowed(authorId: 7, value: true, nickname: '作者');
    await h.repo.bindAccount('remote_1');
    await pump();

    final streams = <Stream<List<LibraryItem>>>[
      h.repo.watchHistory(),
      h.repo.watchCollects(),
      h.repo.watchLikes(),
      h.repo.watchFollows(),
    ];
    final latest = List<List<LibraryItem>>.filled(4, const []);
    final subs = <StreamSubscription<List<LibraryItem>>>[];
    for (var i = 0; i < streams.length; i++) {
      subs.add(streams[i].listen((items) => latest[i] = items));
    }
    addTearDown(() async {
      for (final s in subs) {
        await s.cancel();
      }
    });
    await pump();
    expect(latest.map((e) => e.length), [1, 1, 1, 1]);

    await h.repo.unbindAccount();
    await pump();
    // 退出登录只解除远端绑定，不隐藏/删除本机 SQLite 数据
    expect(await h.repo.isAnonymous(), isTrue);
    expect(await h.repo.activeUid(), isNot('remote_1'));
    expect(latest.map((e) => e.length), [1, 1, 1, 1]);
    expect(latest[0].single.title, '历史');
  });

  test('并发 ensureAnonymousAccount 只创建一个匿名账号', () async {
    final uids = await Future.wait([
      for (var i = 0; i < 6; i++) h.repo.ensureAnonymousAccount(),
    ]);
    expect(uids.toSet().length, 1);
    expect(await h.repo.activeUid(), uids.first);
    final accounts = await (h.db.select(h.db.appAccounts)).get();
    expect(accounts.length, 1);
  });

  test('取消 watch 订阅后不再收到后续写入通知', () async {
    var count = 0;
    final subscription = h.repo.watchHistory().listen((_) => count++);
    await pump();
    await h.repo.recordHistory(videoId: 'v1', ep: 1);
    await pump();
    expect(count, greaterThan(0));
    final before = count;

    await subscription.cancel();
    await h.repo.recordHistory(videoId: 'v2', ep: 1);
    await pump();
    expect(count, before);
  });

  test('同集 0 值起播占位不清空观看进度；切集与显式重播允许归零', () async {
    await h.repo.recordHistory(
      videoId: 'v-progress',
      ep: 2,
      positionMs: 42000,
      title: '剧',
    );
    // 起播前/切页时的 0 值占位不得抹掉已有位置
    await h.repo.recordHistory(videoId: 'v-progress', ep: 2, positionMs: 0);
    var rows = await (h.db.select(h.db.watchHistories)).get();
    expect(rows.single.positionMs, 42000);

    // 续播落地前播放器短暂回传的非零低位也不得回退进度
    await h.repo.recordHistory(videoId: 'v-progress', ep: 2, positionMs: 18000);
    rows = await (h.db.select(h.db.watchHistories)).get();
    expect(rows.single.positionMs, 42000);

    // 切到新集允许从 0 开始
    await h.repo.recordHistory(videoId: 'v-progress', ep: 3, positionMs: 0);
    rows = await (h.db.select(h.db.watchHistories)).get();
    expect(rows.single.lastEp, 3);
    expect(rows.single.positionMs, 0);

    // 显式重播（resetPosition）允许把当前集归零
    await h.repo.recordHistory(videoId: 'v-progress', ep: 3, positionMs: 15000);
    await h.repo.recordHistory(
      videoId: 'v-progress',
      ep: 3,
      positionMs: 0,
      resetPosition: true,
    );
    rows = await (h.db.select(h.db.watchHistories)).get();
    expect(rows.single.positionMs, 0);
  });
}

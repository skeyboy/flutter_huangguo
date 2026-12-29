import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';
import 'models.dart';

/// 本地个人库仓储：匿名账号、互动写入、离线队列与合并。
class LocalLibraryRepository {
  LocalLibraryRepository(this._db, this._prefs);

  static const String activeUidKey = 'hg_active_account_uid';

  final AppDatabase _db;
  final SharedPreferences _prefs;

  /// 活跃账号变更广播，供 watch 流在登录/登出切换 uid 时自动重绑查询。
  final StreamController<String> _activeUidChanges =
      StreamController<String>.broadcast();

  /// 并发调用 ensureAnonymousAccount 时共用同一次初始化，避免创建多个匿名 uid。
  Future<String>? _ensuringAnon;

  int _now() => DateTime.now().millisecondsSinceEpoch;

  void _notifyActiveUid(String uid) {
    if (!_activeUidChanges.isClosed && uid.isNotEmpty) {
      _activeUidChanges.add(uid);
    }
  }

  /// 释放账号变更广播；仅在仓储实例销毁时调用。
  Future<void> dispose() => _activeUidChanges.close();

  String _newAnonymousUid() {
    final random = Random();
    final suffix = List<int>.generate(
      8,
      (_) => random.nextInt(16),
    ).map((v) => v.toRadixString(16)).join();
    return 'anon_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_$suffix';
  }

  Future<void> _ensureAccountRow(
    String uid, {
    required bool isAnonymous,
    required int now,
  }) async {
    final existing = await (_db.select(
      _db.appAccounts,
    )..where((t) => t.uid.equals(uid))).getSingleOrNull();
    if (existing != null) {
      if (!isAnonymous && existing.isAnonymous) {
        await (_db.update(_db.appAccounts)..where((t) => t.uid.equals(uid)))
            .write(AppAccountsCompanion(isAnonymous: Value(false)));
      }
      return;
    }
    await _db
        .into(_db.appAccounts)
        .insert(
          AppAccountsCompanion(
            uid: Value(uid),
            isAnonymous: Value(isAnonymous),
            createdAt: Value(now),
          ),
        );
  }

  /// 幂等获取匿名账号（若已有活跃账号则直接复用），并发调用共享同一次执行。
  Future<String> ensureAnonymousAccount() {
    final pending = _ensuringAnon;
    if (pending != null) return pending;
    final future = _ensureAnonymousAccountOnce();
    _ensuringAnon = future;
    return future.whenComplete(() {
      if (identical(_ensuringAnon, future)) _ensuringAnon = null;
    });
  }

  Future<String> _ensureAnonymousAccountOnce() async {
    final stored = _prefs.getString(activeUidKey);
    if (stored != null && stored.isNotEmpty) {
      final row = await (_db.select(
        _db.appAccounts,
      )..where((t) => t.uid.equals(stored))).getSingleOrNull();
      if (row != null) return stored;
      await _ensureAccountRow(stored, isAnonymous: true, now: _now());
      await _saveActiveUid(stored);
      return stored;
    }

    // 复用尚未合并的匿名账号，避免重复创建。
    final reusable =
        await (_db.select(_db.appAccounts)
              ..where((t) => t.isAnonymous.equals(true) & t.mergedInto.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .getSingleOrNull();
    final uid = reusable?.uid ?? _newAnonymousUid();
    if (reusable == null) {
      await _ensureAccountRow(uid, isAnonymous: true, now: _now());
    }
    await _saveActiveUid(uid);
    return uid;
  }

  Future<String> activeUid() async {
    final stored = _prefs.getString(activeUidKey);
    if (stored != null && stored.isNotEmpty) {
      final row = await (_db.select(
        _db.appAccounts,
      )..where((t) => t.uid.equals(stored))).getSingleOrNull();
      if (row != null) return stored;
    }
    return ensureAnonymousAccount();
  }

  Future<bool> isAnonymous() async {
    final uid = await activeUid();
    final row = await (_db.select(
      _db.appAccounts,
    )..where((t) => t.uid.equals(uid))).getSingleOrNull();
    return row?.isAnonymous ?? true;
  }

  Future<void> _saveActiveUid(String uid) async {
    await _prefs.setString(activeUidKey, uid);
    _notifyActiveUid(uid);
  }

  /// 活跃账号 uid 流：订阅后立即发出当前 uid，之后每次账号切换都会发出新 uid。
  ///
  /// 先订阅变更广播再读取当前 uid，避免读取与切换之间出现事件空档。
  Stream<String> activeUidStream() {
    late final StreamController<String> controller;
    StreamSubscription<String>? changeSub;
    final buffered = <String>[];
    var ready = false;
    var cancelled = false;
    var last = '';

    void emit(String uid) {
      if (cancelled || controller.isClosed || uid.isEmpty || uid == last) {
        return;
      }
      last = uid;
      controller.add(uid);
    }

    controller = StreamController<String>(
      onListen: () {
        changeSub = _activeUidChanges.stream.listen(
          (uid) => ready ? emit(uid) : buffered.add(uid),
          onError: controller.addError,
        );
        unawaited(
          activeUid().then((uid) {
            if (cancelled || controller.isClosed) return;
            ready = true;
            emit(uid);
            for (final queued in buffered) {
              emit(queued);
            }
            buffered.clear();
          }, onError: controller.addError),
        );
      },
      onCancel: () async {
        cancelled = true;
        buffered.clear();
        await changeSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// 将依赖 activeUid 的流包装为随账号切换自动重绑的流，并在取消订阅时完整释放。
  Stream<T> _watchActiveUidScope<T>(Stream<T> Function(String uid) forUid) {
    late final StreamController<T> controller;
    StreamSubscription<String>? uidSub;
    StreamSubscription<T>? dataSub;
    var cancelled = false;

    controller = StreamController<T>(
      onListen: () {
        uidSub = activeUidStream().listen(
          (uid) {
            if (cancelled || controller.isClosed) return;
            final previous = dataSub;
            dataSub = forUid(uid).listen(
              (value) {
                if (!cancelled && !controller.isClosed) controller.add(value);
              },
              onError: (Object error, StackTrace st) {
                if (!cancelled && !controller.isClosed) {
                  controller.addError(error, st);
                }
              },
            );
            unawaited(previous?.cancel());
          },
          onError: (Object error, StackTrace st) {
            if (!cancelled && !controller.isClosed) {
              controller.addError(error, st);
            }
          },
        );
      },
      onPause: () {
        uidSub?.pause();
        dataSub?.pause();
      },
      onResume: () {
        uidSub?.resume();
        dataSub?.resume();
      },
      onCancel: () async {
        cancelled = true;
        await dataSub?.cancel();
        await uidSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// 首次绑定远端账号：把匿名数据合并到 uid 并切换活跃账号。
  Future<void> bindAccount(String uid) async {
    final now = _now();
    final current = _prefs.getString(activeUidKey) ?? '';
    await _db.transaction(() async {
      await _ensureAccountRow(uid, isAnonymous: false, now: now);
      if (current.isNotEmpty && current != uid) {
        final currentRow = await (_db.select(
          _db.appAccounts,
        )..where((t) => t.uid.equals(current))).getSingleOrNull();
        if (currentRow != null && currentRow.isAnonymous) {
          await mergeAnonymousInto(uid);
        }
      }
      await _ensureAccountRow(uid, isAnonymous: false, now: now);
      await _saveActiveUid(uid);
    });
  }

  /// 退出登录：解除远端账号绑定并回退到本地匿名账号。
  ///
  /// 「我的」列表为本地 SQLite 数据展示，不依赖登录态，因此退出登录时
  /// 把当前账号名下的历史/收藏/点赞/关注与待同步队列迁移到匿名账号后
  /// 再切换活跃账号，保证退出后列表内容仍在；重新登录时可再次合并同步。
  Future<void> unbindAccount() async {
    final now = _now();
    await _db.transaction(() async {
      final current = _prefs.getString(activeUidKey) ?? '';
      final reusable =
          await (_db.select(_db.appAccounts)
                ..where(
                  (t) => t.isAnonymous.equals(true) & t.mergedInto.isNull(),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
              .getSingleOrNull();
      final uid = reusable?.uid ?? _newAnonymousUid();
      if (reusable == null) {
        await _ensureAccountRow(uid, isAnonymous: true, now: now);
      }
      if (current.isNotEmpty && current != uid) {
        final currentRow =
            await (_db.select(
                  _db.appAccounts,
                )..where((t) => t.uid.equals(current)))
                .getSingleOrNull();
        if (currentRow != null) {
          await _mergeHistories(current, uid);
          await _mergeCollects(current, uid);
          await _mergeLikes(current, uid);
          await _mergeFollows(current, uid);
          await (_db.update(_db.syncQueue)
                ..where((q) => q.accountUid.equals(current)))
              .write(SyncQueueCompanion(accountUid: Value(uid)));
        }
      }
      await _saveActiveUid(uid);
    });
  }

  /// 标签持久化编码：空列表不覆盖已有值。
  static String _encodeTags(List<String>? tags) {
    if (tags == null || tags.isEmpty) return '';
    final cleaned = <String>[];
    for (final tag in tags) {
      final t = tag.trim();
      if (t.isNotEmpty && !cleaned.contains(t)) cleaned.add(t);
    }
    if (cleaned.isEmpty) return '';
    try {
      return jsonEncode(cleaned);
    } catch (_) {
      return '';
    }
  }

  /// 安全解析标签列，兼容历史空值或非 JSON 文本。
  static List<String> _decodeTags(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }
    } catch (_) {
      // 回退到逗号分隔
    }
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> upsertVideo({
    required String videoId,
    String title = '',
    String cover = '',
    double score = 0,
    int episodeCount = 0,
    String? categoryName,
    int? authorId,
    String? authorName,
    String? authorAvatar,
    List<String>? tags,
  }) async {
    final existing = await (_db.select(
      _db.videoResources,
    )..where((t) => t.videoId.equals(videoId))).getSingleOrNull();
    final now = _now();
    final encodedTags = _encodeTags(tags);
    await _db
        .into(_db.videoResources)
        .insertOnConflictUpdate(
          VideoResourcesCompanion(
            videoId: Value(videoId),
            title: Value(title.isNotEmpty ? title : (existing?.title ?? '')),
            cover: Value(cover.isNotEmpty ? cover : (existing?.cover ?? '')),
            score: Value(score != 0 ? score : (existing?.score ?? 0)),
            episodeCount: Value(
              episodeCount != 0 ? episodeCount : (existing?.episodeCount ?? 0),
            ),
            categoryName: Value(categoryName ?? existing?.categoryName),
            tags: Value(
              encodedTags.isNotEmpty ? encodedTags : (existing?.tags ?? ''),
            ),
            authorId: Value(authorId ?? existing?.authorId),
            authorName: Value(authorName ?? existing?.authorName),
            authorAvatar: Value(authorAvatar ?? existing?.authorAvatar),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> upsertAuthor({
    required int authorId,
    String nickname = '',
    String avatar = '',
    String? avatarColor,
    String? sign,
  }) async {
    final existing = await (_db.select(
      _db.authorResources,
    )..where((t) => t.authorId.equals(authorId))).getSingleOrNull();
    await _db
        .into(_db.authorResources)
        .insertOnConflictUpdate(
          AuthorResourcesCompanion(
            authorId: Value(authorId),
            nickname: Value(
              nickname.isNotEmpty ? nickname : (existing?.nickname ?? ''),
            ),
            avatar: Value(
              avatar.isNotEmpty ? avatar : (existing?.avatar ?? ''),
            ),
            avatarColor: Value(avatarColor ?? existing?.avatarColor),
            sign: Value(sign ?? existing?.sign),
            updatedAt: Value(_now()),
          ),
        );
  }

  Future<void> _enqueue({
    required String uid,
    required LibraryKind kind,
    required String targetId,
    required String op,
    required int ep,
    required int positionMs,
    required int createdAt,
    required bool synced,
  }) async {
    await _db
        .into(_db.syncQueue)
        .insert(
          SyncQueueCompanion(
            accountUid: Value(uid),
            kind: Value(kind.name),
            targetId: Value(targetId),
            op: Value(op),
            ep: Value(ep),
            positionMs: Value(positionMs),
            createdAt: Value(createdAt),
            synced: Value(synced),
          ),
        );
  }

  Future<void> recordHistory({
    required String videoId,
    required int ep,
    int positionMs = 0,
    String? title,
    String? cover,
    double? score,
    int? episodeCount,
    String? categoryName,
    int? authorId,
    String? authorName,
    String? authorAvatar,
    List<String>? tags,
    bool? finished,
    bool synced = false,
    bool enqueue = true,
    bool resetPosition = false,
  }) async {
    final uid = await activeUid();
    final now = _now();
    await _db.transaction(() async {
      await upsertVideo(
        videoId: videoId,
        title: title ?? '',
        cover: cover ?? '',
        score: score ?? 0,
        episodeCount: episodeCount ?? 0,
        categoryName: categoryName,
        authorId: authorId,
        authorName: authorName,
        authorAvatar: authorAvatar,
        tags: tags,
      );
      final videoRow = await (_db.select(
        _db.videoResources,
      )..where((t) => t.videoId.equals(videoId))).getSingleOrNull();
      final existing = await (_db.select(
        _db.watchHistories,
      )..where(
          (t) => t.accountUid.equals(uid) & t.videoId.equals(videoId),
        )).getSingleOrNull();
      final totalEpisodes = videoRow?.episodeCount ?? 0;
      final inferred = totalEpisodes > 0 && ep >= totalEpisodes;
      // 已看完状态为单调标记：后续普通进度写入不会把它覆盖回未看完
      final resolvedFinished =
          (existing?.finished ?? false) || (finished ?? inferred);
      // 同一集起播/切页/续播落地前的低位不得抹掉已有观看位置；
      // 仅重播（resetPosition）或切到新集（lastEp 不同）允许从 0 开始。
      final effectivePosition = (!resetPosition &&
              existing != null &&
              existing.lastEp == ep &&
              positionMs < existing.positionMs)
          ? existing.positionMs
          : positionMs;
      await _db
          .into(_db.watchHistories)
          .insert(
            WatchHistoriesCompanion(
              accountUid: Value(uid),
              videoId: Value(videoId),
              lastEp: Value(ep),
              positionMs: Value(effectivePosition),
              syncState: Value(synced ? 1 : 0),
              finished: Value(resolvedFinished),
              watchedAt: Value(now),
              createdAt: Value(now),
            ),
            onConflict: UpsertClause.doUpdate(
              (_) => WatchHistoriesCompanion(
                lastEp: Value(ep),
                positionMs: Value(effectivePosition),
                syncState: Value(synced ? 1 : 0),
                finished: Value(resolvedFinished),
                watchedAt: Value(now),
              ),
              target: [
                _db.watchHistories.accountUid,
                _db.watchHistories.videoId,
              ],
            ),
          );
      if (enqueue) {
        await _enqueue(
          uid: uid,
          kind: LibraryKind.history,
          targetId: videoId,
          op: 'set',
          ep: ep,
          positionMs: effectivePosition,
          createdAt: now,
          synced: synced,
        );
      }
    });
  }

  Future<void> removeHistory(String videoId) async {
    final uid = await activeUid();
    final now = _now();
    await _db.transaction(() async {
      await (_db.delete(
            _db.watchHistories,
          )..where((t) => t.accountUid.equals(uid) & t.videoId.equals(videoId)))
          .go();
      await _enqueue(
        uid: uid,
        kind: LibraryKind.history,
        targetId: videoId,
        op: 'delete',
        ep: 0,
        positionMs: 0,
        createdAt: now,
        synced: false,
      );
    });
  }

  Future<void> setCollected({
    required String videoId,
    required bool value,
    int? ep,
    String? title,
    String? cover,
    double? score,
    int? episodeCount,
    String? categoryName,
    int? authorId,
    String? authorName,
    String? authorAvatar,
    List<String>? tags,
    bool synced = false,
    bool enqueue = true,
  }) async {
    final uid = await activeUid();
    final now = _now();
    await _db.transaction(() async {
      if (value) {
        await upsertVideo(
          videoId: videoId,
          title: title ?? '',
          cover: cover ?? '',
          score: score ?? 0,
          episodeCount: episodeCount ?? 0,
          categoryName: categoryName,
          authorId: authorId,
          authorName: authorName,
          authorAvatar: authorAvatar,
          tags: tags,
        );
        await _db
            .into(_db.collects)
            .insert(
              CollectsCompanion(
                accountUid: Value(uid),
                videoId: Value(videoId),
                ep: Value(ep ?? 0),
                syncState: Value(synced ? 1 : 0),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              onConflict: UpsertClause.doUpdate(
                (_) => CollectsCompanion(
                  ep: Value(ep ?? 0),
                  syncState: Value(synced ? 1 : 0),
                  updatedAt: Value(now),
                ),
                target: [_db.collects.accountUid, _db.collects.videoId],
              ),
            );
      } else {
        await (_db.delete(_db.collects)..where(
              (t) => t.accountUid.equals(uid) & t.videoId.equals(videoId),
            ))
            .go();
      }
      if (enqueue) {
        await _enqueue(
          uid: uid,
          kind: LibraryKind.collect,
          targetId: videoId,
          op: value ? 'set' : 'delete',
          ep: ep ?? 0,
          positionMs: 0,
          createdAt: now,
          synced: synced,
        );
      }
    });
  }

  Future<void> setLiked({
    required String videoId,
    required bool value,
    int? ep,
    String? title,
    String? cover,
    double? score,
    int? episodeCount,
    String? categoryName,
    int? authorId,
    String? authorName,
    String? authorAvatar,
    List<String>? tags,
    bool synced = false,
    bool enqueue = true,
  }) async {
    final uid = await activeUid();
    final now = _now();
    await _db.transaction(() async {
      if (value) {
        await upsertVideo(
          videoId: videoId,
          title: title ?? '',
          cover: cover ?? '',
          score: score ?? 0,
          episodeCount: episodeCount ?? 0,
          categoryName: categoryName,
          authorId: authorId,
          authorName: authorName,
          authorAvatar: authorAvatar,
          tags: tags,
        );
        await _db
            .into(_db.likes)
            .insert(
              LikesCompanion(
                accountUid: Value(uid),
                videoId: Value(videoId),
                syncState: Value(synced ? 1 : 0),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              onConflict: UpsertClause.doUpdate(
                (_) => LikesCompanion(
                  syncState: Value(synced ? 1 : 0),
                  updatedAt: Value(now),
                ),
                target: [_db.likes.accountUid, _db.likes.videoId],
              ),
            );
      } else {
        await (_db.delete(_db.likes)..where(
              (t) => t.accountUid.equals(uid) & t.videoId.equals(videoId),
            ))
            .go();
      }
      if (enqueue) {
        await _enqueue(
          uid: uid,
          kind: LibraryKind.like,
          targetId: videoId,
          op: value ? 'set' : 'delete',
          ep: ep ?? 0,
          positionMs: 0,
          createdAt: now,
          synced: synced,
        );
      }
    });
  }

  Future<void> setFollowed({
    required int authorId,
    required bool value,
    String? nickname,
    String? avatar,
    String? avatarColor,
    String? sign,
    bool synced = false,
    bool enqueue = true,
  }) async {
    final uid = await activeUid();
    final now = _now();
    final targetId = '$authorId';
    await _db.transaction(() async {
      if (value) {
        await upsertAuthor(
          authorId: authorId,
          nickname: nickname ?? '',
          avatar: avatar ?? '',
          avatarColor: avatarColor,
          sign: sign,
        );
        await _db
            .into(_db.follows)
            .insert(
              FollowsCompanion(
                accountUid: Value(uid),
                authorId: Value(authorId),
                syncState: Value(synced ? 1 : 0),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
              onConflict: UpsertClause.doUpdate(
                (_) => FollowsCompanion(
                  syncState: Value(synced ? 1 : 0),
                  updatedAt: Value(now),
                ),
                target: [_db.follows.accountUid, _db.follows.authorId],
              ),
            );
      } else {
        await (_db.delete(_db.follows)..where(
              (t) => t.accountUid.equals(uid) & t.authorId.equals(authorId),
            ))
            .go();
      }
      if (enqueue) {
        await _enqueue(
          uid: uid,
          kind: LibraryKind.follow,
          targetId: targetId,
          op: value ? 'set' : 'delete',
          ep: 0,
          positionMs: 0,
          createdAt: now,
          synced: synced,
        );
      }
    });
  }

  static String _formatScore(double score) {
    if (score == score.roundToDouble()) return score.toStringAsFixed(0);
    return score.toStringAsFixed(1);
  }

  static String _videoSubtitle(
    LibraryKind kind, {
    required int ep,
    required double score,
    required int episodeCount,
    String? categoryName,
  }) {
    if (kind == LibraryKind.history) {
      final buffer = StringBuffer('看到第$ep集');
      if (categoryName != null && categoryName.isNotEmpty) {
        buffer.write(' · $categoryName');
      }
      return buffer.toString();
    }
    final parts = <String>[];
    if (episodeCount > 0) parts.add('$episodeCount集');
    if (score > 0) parts.add('评分 ${_formatScore(score)}');
    return parts.join(' · ');
  }

  Stream<List<LibraryItem>> _watchKind(LibraryKind kind) =>
      _watchActiveUidScope((uid) => _watchKindForUid(kind, uid));

  Stream<List<LibraryItem>> _watchKindForUid(LibraryKind kind, String uid) {
    switch (kind) {
      case LibraryKind.history:
        final query =
            _db.select(_db.watchHistories).join([
                leftOuterJoin(
                  _db.videoResources,
                  _db.videoResources.videoId.equalsExp(
                    _db.watchHistories.videoId,
                  ),
                ),
              ])
              ..where(_db.watchHistories.accountUid.equals(uid))
              ..orderBy([OrderingTerm.desc(_db.watchHistories.watchedAt)]);
        return query.map((row) {
          final h = row.readTable(_db.watchHistories);
          final v = row.readTableOrNull(_db.videoResources);
          final title = (v?.title ?? '').isEmpty ? h.videoId : v!.title;
          return LibraryItem(
            kind: LibraryKind.history,
            targetId: h.videoId,
            title: title,
            cover: v?.cover ?? '',
            subtitle: _videoSubtitle(
              LibraryKind.history,
              ep: h.lastEp,
              score: v?.score ?? 0,
              episodeCount: v?.episodeCount ?? 0,
              categoryName: v?.categoryName,
            ),
            ep: h.lastEp,
            score: v?.score ?? 0,
            episodeCount: v?.episodeCount ?? 0,
            updatedAt: h.watchedAt,
            syncState: h.syncState,
            finished: h.finished ||
                ((v?.episodeCount ?? 0) > 0 &&
                    h.lastEp >= (v?.episodeCount ?? 0)),
            category: v?.categoryName ?? '',
            tags: _decodeTags(v?.tags),
          );
        }).watch();
      case LibraryKind.collect:
        final query =
            _db.select(_db.collects).join([
                leftOuterJoin(
                  _db.videoResources,
                  _db.videoResources.videoId.equalsExp(_db.collects.videoId),
                ),
              ])
              ..where(_db.collects.accountUid.equals(uid))
              ..orderBy([OrderingTerm.desc(_db.collects.createdAt)]);
        return query.map((row) {
          final c = row.readTable(_db.collects);
          final v = row.readTableOrNull(_db.videoResources);
          return LibraryItem(
            kind: LibraryKind.collect,
            targetId: c.videoId,
            title: (v?.title ?? '').isEmpty ? c.videoId : v!.title,
            cover: v?.cover ?? '',
            subtitle: _videoSubtitle(
              LibraryKind.collect,
              ep: c.ep,
              score: v?.score ?? 0,
              episodeCount: v?.episodeCount ?? 0,
              categoryName: v?.categoryName,
            ),
            ep: c.ep,
            score: v?.score ?? 0,
            episodeCount: v?.episodeCount ?? 0,
            updatedAt: c.createdAt,
            syncState: c.syncState,
            category: v?.categoryName ?? '',
            tags: _decodeTags(v?.tags),
          );
        }).watch();
      case LibraryKind.like:
        final query =
            _db.select(_db.likes).join([
                leftOuterJoin(
                  _db.videoResources,
                  _db.videoResources.videoId.equalsExp(_db.likes.videoId),
                ),
              ])
              ..where(_db.likes.accountUid.equals(uid))
              ..orderBy([OrderingTerm.desc(_db.likes.createdAt)]);
        return query.map((row) {
          final l = row.readTable(_db.likes);
          final v = row.readTableOrNull(_db.videoResources);
          return LibraryItem(
            kind: LibraryKind.like,
            targetId: l.videoId,
            title: (v?.title ?? '').isEmpty ? l.videoId : v!.title,
            cover: v?.cover ?? '',
            subtitle: _videoSubtitle(
              LibraryKind.like,
              ep: 0,
              score: v?.score ?? 0,
              episodeCount: v?.episodeCount ?? 0,
              categoryName: v?.categoryName,
            ),
            ep: 0,
            score: v?.score ?? 0,
            episodeCount: v?.episodeCount ?? 0,
            updatedAt: l.createdAt,
            syncState: l.syncState,
            category: v?.categoryName ?? '',
            tags: _decodeTags(v?.tags),
          );
        }).watch();
      case LibraryKind.follow:
        final query =
            _db.select(_db.follows).join([
                leftOuterJoin(
                  _db.authorResources,
                  _db.authorResources.authorId.equalsExp(_db.follows.authorId),
                ),
              ])
              ..where(_db.follows.accountUid.equals(uid))
              ..orderBy([OrderingTerm.desc(_db.follows.createdAt)]);
        return query.map((row) {
          final f = row.readTable(_db.follows);
          final a = row.readTableOrNull(_db.authorResources);
          final targetId = '${f.authorId}';
          return LibraryItem(
            kind: LibraryKind.follow,
            targetId: targetId,
            title: (a?.nickname ?? '').isEmpty ? targetId : a!.nickname,
            cover: a?.avatar ?? '',
            subtitle: a?.sign ?? '',
            avatarColor: a?.avatarColor,
            ep: 0,
            score: 0,
            episodeCount: 0,
            updatedAt: f.createdAt,
            syncState: f.syncState,
          );
        }).watch();
    }
  }

  Stream<List<LibraryItem>> watchHistory() => _watchKind(LibraryKind.history);
  Stream<List<LibraryItem>> watchCollects() => _watchKind(LibraryKind.collect);
  Stream<List<LibraryItem>> watchLikes() => _watchKind(LibraryKind.like);
  Stream<List<LibraryItem>> watchFollows() => _watchKind(LibraryKind.follow);

  Future<int> countOf(LibraryKind kind) async {
    final uid = await activeUid();
    switch (kind) {
      case LibraryKind.history:
        final row =
            await (_db.selectOnly(_db.watchHistories)
                  ..addColumns([countAll()])
                  ..where(_db.watchHistories.accountUid.equals(uid)))
                .getSingle();
        return row.read(countAll()) ?? 0;
      case LibraryKind.collect:
        final row =
            await (_db.selectOnly(_db.collects)
                  ..addColumns([countAll()])
                  ..where(_db.collects.accountUid.equals(uid)))
                .getSingle();
        return row.read(countAll()) ?? 0;
      case LibraryKind.like:
        final row =
            await (_db.selectOnly(_db.likes)
                  ..addColumns([countAll()])
                  ..where(_db.likes.accountUid.equals(uid)))
                .getSingle();
        return row.read(countAll()) ?? 0;
      case LibraryKind.follow:
        final row =
            await (_db.selectOnly(_db.follows)
                  ..addColumns([countAll()])
                  ..where(_db.follows.accountUid.equals(uid)))
                .getSingle();
        return row.read(countAll()) ?? 0;
    }
  }

  Future<List<PendingMutation>> pendingMutations() async {
    final uid = await activeUid();
    final rows =
        await (_db.select(_db.syncQueue)
              ..where((q) => q.accountUid.equals(uid) & q.synced.equals(false))
              ..orderBy([
                (q) => OrderingTerm.asc(q.createdAt),
                (q) => OrderingTerm.asc(q.id),
              ]))
            .get();
    return [
      for (final r in rows)
        PendingMutation(
          id: r.id,
          kind: LibraryKind.values.byName(r.kind),
          targetId: r.targetId,
          op: r.op,
          ep: r.ep,
          positionMs: r.positionMs,
          createdAt: r.createdAt,
        ),
    ];
  }

  Future<void> markSynced(int mutationId) async {
    await (_db.update(_db.syncQueue)..where((q) => q.id.equals(mutationId)))
        .write(SyncQueueCompanion(synced: Value(true)));
  }

  /// 将匿名账号下的互动数据与待同步队列合并到 remoteUid（较新者胜）。
  Future<void> mergeAnonymousInto(String remoteUid) async {
    final now = _now();
    await _db.transaction(() async {
      await _ensureAccountRow(remoteUid, isAnonymous: false, now: now);
      final currentUid = _prefs.getString(activeUidKey) ?? '';
      final anonRows =
          await (_db.select(_db.appAccounts)..where(
                (t) => t.isAnonymous.equals(true) & t.mergedInto.isNull(),
              ))
              .get();
      final sources = <String>{for (final a in anonRows) a.uid};
      if (currentUid.isNotEmpty) sources.add(currentUid);
      sources.remove(remoteUid);

      for (final source in sources) {
        await _mergeHistories(source, remoteUid);
        await _mergeCollects(source, remoteUid);
        await _mergeLikes(source, remoteUid);
        await _mergeFollows(source, remoteUid);
        await (_db.update(_db.syncQueue)
              ..where((q) => q.accountUid.equals(source)))
            .write(SyncQueueCompanion(accountUid: Value(remoteUid)));
        await (_db.update(
          _db.appAccounts,
        )..where((a) => a.uid.equals(source))).write(
          AppAccountsCompanion(
            mergedAt: Value(now),
            mergedInto: Value(remoteUid),
          ),
        );
      }
      await _saveActiveUid(remoteUid);
    });
  }

  Future<void> _mergeHistories(String from, String to) async {
    final src = await (_db.select(
      _db.watchHistories,
    )..where((t) => t.accountUid.equals(from))).get();
    final dst = await (_db.select(
      _db.watchHistories,
    )..where((t) => t.accountUid.equals(to))).get();
    final dstByVideo = {for (final r in dst) r.videoId: r};
    for (final r in src) {
      final existing = dstByVideo[r.videoId];
      if (existing == null || r.watchedAt >= existing.watchedAt) {
        await _db
            .into(_db.watchHistories)
            .insertOnConflictUpdate(
              WatchHistoriesCompanion(
                accountUid: Value(to),
                videoId: Value(r.videoId),
                lastEp: Value(r.lastEp),
                positionMs: Value(r.positionMs),
                syncState: Value(r.syncState),
                finished: Value(r.finished),
                watchedAt: Value(r.watchedAt),
                createdAt: Value(r.createdAt),
              ),
            );
      }
    }
    await (_db.delete(
      _db.watchHistories,
    )..where((t) => t.accountUid.equals(from))).go();
  }

  Future<void> _mergeCollects(String from, String to) async {
    final src = await (_db.select(
      _db.collects,
    )..where((t) => t.accountUid.equals(from))).get();
    final dst = await (_db.select(
      _db.collects,
    )..where((t) => t.accountUid.equals(to))).get();
    final dstByVideo = {for (final r in dst) r.videoId: r};
    for (final r in src) {
      final existing = dstByVideo[r.videoId];
      if (existing == null || r.updatedAt >= existing.updatedAt) {
        await _db
            .into(_db.collects)
            .insertOnConflictUpdate(
              CollectsCompanion(
                accountUid: Value(to),
                videoId: Value(r.videoId),
                ep: Value(r.ep),
                syncState: Value(r.syncState),
                createdAt: Value(r.createdAt),
                updatedAt: Value(r.updatedAt),
              ),
            );
      }
    }
    await (_db.delete(
      _db.collects,
    )..where((t) => t.accountUid.equals(from))).go();
  }

  Future<void> _mergeLikes(String from, String to) async {
    final src = await (_db.select(
      _db.likes,
    )..where((t) => t.accountUid.equals(from))).get();
    final dst = await (_db.select(
      _db.likes,
    )..where((t) => t.accountUid.equals(to))).get();
    final dstByVideo = {for (final r in dst) r.videoId: r};
    for (final r in src) {
      final existing = dstByVideo[r.videoId];
      if (existing == null || r.updatedAt >= existing.updatedAt) {
        await _db
            .into(_db.likes)
            .insertOnConflictUpdate(
              LikesCompanion(
                accountUid: Value(to),
                videoId: Value(r.videoId),
                syncState: Value(r.syncState),
                createdAt: Value(r.createdAt),
                updatedAt: Value(r.updatedAt),
              ),
            );
      }
    }
    await (_db.delete(_db.likes)..where((t) => t.accountUid.equals(from))).go();
  }

  Future<void> _mergeFollows(String from, String to) async {
    final src = await (_db.select(
      _db.follows,
    )..where((t) => t.accountUid.equals(from))).get();
    final dst = await (_db.select(
      _db.follows,
    )..where((t) => t.accountUid.equals(to))).get();
    final dstByAuthor = {for (final r in dst) r.authorId: r};
    for (final r in src) {
      final existing = dstByAuthor[r.authorId];
      if (existing == null || r.updatedAt >= existing.updatedAt) {
        await _db
            .into(_db.follows)
            .insertOnConflictUpdate(
              FollowsCompanion(
                accountUid: Value(to),
                authorId: Value(r.authorId),
                syncState: Value(r.syncState),
                createdAt: Value(r.createdAt),
                updatedAt: Value(r.updatedAt),
              ),
            );
      }
    }
    await (_db.delete(
      _db.follows,
    )..where((t) => t.accountUid.equals(from))).go();
  }
}

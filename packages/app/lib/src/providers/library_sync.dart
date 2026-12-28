import 'dart:async';

import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

/// 本地互动库与云端账号之间的 Best-effort 同步服务。
///
/// 免登录期间所有点赞/收藏/关注/观看历史写入本地 SQLite 并排队；
/// 首次登录/注册后先合并匿名数据到远端 uid，再推送待同步操作并拉取云端列表。
class LibrarySyncService {
  LibrarySyncService(this._local, this._repo, this._store);

  final LocalLibraryRepository _local;
  final HuangguoRepository _repo;
  final TokenStore _store;

  Future<void>? _inFlight;

  /// 会话代次：登录/登出时自增，令旧的异步同步结果失效，避免跨账号写入。
  int _generation = 0;

  Future<void> ensureAnonymous() async {
    try {
      await _local.ensureAnonymousAccount();
    } catch (_) {
      // 不阻塞启动
    }
  }

  Future<void> onLogin(String remoteUid) async {
    final generation = ++_generation;
    try {
      await _local.bindAccount(remoteUid);
    } catch (_) {
      // 合并失败不影响登录流程
    }
    if (generation != _generation) return;
    try {
      await syncNow();
    } catch (_) {}
  }

  Future<void> onLogout() async {
    _generation++;
    // 等待在途同步结束，避免其把远端数据写入新回退的匿名账号
    try {
      await _inFlight;
    } catch (_) {}
    try {
      await _local.unbindAccount();
    } catch (_) {}
  }

  /// 合并并发刷新请求：同一时刻只跑一轮同步，后来者等待同一 Future。
  Future<void> syncNow() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final future = _syncNowOnce();
    _inFlight = future;
    return future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
  }

  Future<void> _syncNowOnce() async {
    final generation = _generation;
    try {
      final token = await _store.getToken();
      if (token == null || token.isEmpty) return;
    } catch (_) {
      return;
    }
    try {
      await _pushPending(generation);
      if (generation != _generation) return;
      await _pullCloud(generation);
    } catch (_) {
      // 同步全程 best-effort
    }
  }

  Future<void> _pushPending(int generation) async {
    List<PendingMutation> mutations;
    try {
      mutations = await _local.pendingMutations();
    } catch (_) {
      return;
    }
    for (final m in mutations) {
      if (generation != _generation) return;
      try {
        final set = m.op == 'set';
        switch (m.kind) {
          case LibraryKind.like:
            await _repo.setLike(m.targetId, set, ep: m.ep > 0 ? m.ep : null);
            break;
          case LibraryKind.collect:
            await _repo.setCollect(m.targetId, set, ep: m.ep > 0 ? m.ep : null);
            break;
          case LibraryKind.follow:
            await _repo.setFollow(m.targetId, set);
            break;
          case LibraryKind.history:
            if (set) {
              await _repo.syncHistory(
                m.targetId,
                m.ep < 1 ? 1 : m.ep,
                Duration(milliseconds: m.positionMs),
              );
            }
            break;
        }
        await _local.markSynced(m.id);
      } on AuthFailure {
        // 登录态失效，中止本轮推送，下轮再试
        return;
      } catch (_) {
        // 单条失败跳过，下一轮重试
      }
    }
  }

  Future<void> _pullCloud(int generation) async {
    await _mergeHistoryItems(() => _repo.myHistory(1), generation);
    if (generation != _generation) return;
    await _mergeCollects(() => _repo.myCollects(1), generation);
    if (generation != _generation) return;
    await _mergeVideoCards(() => _repo.myLikes(1), generation);
    if (generation != _generation) return;
    await _mergeFollows(() => _repo.myFollows(1), generation);
  }

  Future<void> _mergeHistoryItems(
    Future<Paged<HistoryItem>> Function() fetch,
    int generation,
  ) async {
    try {
      final page = await fetch();
      for (final item in page.items) {
        if (generation != _generation) return;
        final videoId = item.videoId;
        if (videoId == null || videoId.isEmpty) continue;
        try {
          await _local.recordHistory(
            videoId: videoId,
            ep: item.lastEp != null && item.lastEp! > 0 ? item.lastEp! : 1,
            positionMs: 0,
            title: item.title,
            cover: item.cover,
            categoryName: item.categoryName,
            synced: true,
            enqueue: false,
          );
        } catch (_) {}
      }
    } on AuthFailure {
      rethrow;
    } catch (_) {}
  }

  Future<void> _mergeCollects(
    Future<Paged<HistoryItem>> Function() fetch,
    int generation,
  ) async {
    try {
      final page = await fetch();
      for (final item in page.items) {
        if (generation != _generation) return;
        final videoId = item.videoId;
        if (videoId == null || videoId.isEmpty) continue;
        try {
          await _local.setCollected(
            videoId: videoId,
            value: true,
            ep: item.lastEp != null && item.lastEp! > 0 ? item.lastEp : null,
            title: item.title,
            cover: item.cover,
            categoryName: item.categoryName,
            synced: true,
            enqueue: false,
          );
        } catch (_) {}
      }
    } on AuthFailure {
      rethrow;
    } catch (_) {}
  }

  Future<void> _mergeVideoCards(
    Future<Paged<VideoCard>> Function() fetch,
    int generation,
  ) async {
    try {
      final page = await fetch();
      for (final card in page.items) {
        if (generation != _generation) return;
        if (card.id.isEmpty) continue;
        try {
          await _local.upsertVideo(
            videoId: card.id,
            title: card.title,
            cover: card.cover ?? '',
            score: card.score ?? 0,
            episodeCount: card.episodeCount ?? 0,
            categoryName: card.cateId,
            tags: card.tags,
            authorId: card.authorId,
            authorName: card.authorName,
            authorAvatar: card.authorAvatar,
          );
          await _local.setLiked(
            videoId: card.id,
            value: true,
            ep: card.episodeCount != null && card.episodeCount! > 0 ? 1 : null,
            title: card.title,
            cover: card.cover ?? '',
            score: card.score ?? 0,
            episodeCount: card.episodeCount ?? 0,
            categoryName: card.cateId,
            tags: card.tags,
            authorId: card.authorId,
            authorName: card.authorName,
            authorAvatar: card.authorAvatar,
            synced: true,
            enqueue: false,
          );
        } catch (_) {}
      }
    } on AuthFailure {
      rethrow;
    } catch (_) {}
  }

  Future<void> _mergeFollows(
    Future<Paged<FollowUser>> Function() fetch,
    int generation,
  ) async {
    try {
      final page = await fetch();
      for (final user in page.items) {
        if (generation != _generation) return;
        if (user.id <= 0) continue;
        try {
          await _local.upsertAuthor(
            authorId: user.id,
            nickname: user.nickname ?? '',
            avatar: user.avatar ?? '',
            avatarColor: user.avatarColor,
            sign: user.sign,
          );
          await _local.setFollowed(
            authorId: user.id,
            value: true,
            nickname: user.nickname,
            avatar: user.avatar,
            avatarColor: user.avatarColor,
            sign: user.sign,
            synced: true,
            enqueue: false,
          );
        } catch (_) {}
      }
    } on AuthFailure {
      rethrow;
    } catch (_) {}
  }
}

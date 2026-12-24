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

  bool _syncing = false;

  Future<void> ensureAnonymous() async {
    try {
      await _local.ensureAnonymousAccount();
    } catch (_) {
      // 不阻塞启动
    }
  }

  Future<void> onLogin(String remoteUid) async {
    try {
      await _local.bindAccount(remoteUid);
    } catch (_) {
      // 合并失败不影响登录流程
    }
    try {
      await syncNow();
    } catch (_) {}
  }

  Future<void> onLogout() async {
    try {
      await _local.unbindAccount();
    } catch (_) {}
  }

  Future<void> syncNow() async {
    if (_syncing) return;
    try {
      final token = await _store.getToken();
      if (token == null || token.isEmpty) return;
    } catch (_) {
      return;
    }
    _syncing = true;
    try {
      await _pushPending();
      await _pullCloud();
    } catch (_) {
      // 同步全程 best-effort
    } finally {
      _syncing = false;
    }
  }

  Future<void> _pushPending() async {
    List<PendingMutation> mutations;
    try {
      mutations = await _local.pendingMutations();
    } catch (_) {
      return;
    }
    for (final m in mutations) {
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

  Future<void> _pullCloud() async {
    await _mergeHistoryItems(() => _repo.myHistory(1));
    await _mergeCollects(() => _repo.myCollects(1));
    await _mergeVideoCards(() => _repo.myLikes(1));
    await _mergeFollows(() => _repo.myFollows(1));
  }

  Future<void> _mergeHistoryItems(
    Future<Paged<HistoryItem>> Function() fetch,
  ) async {
    try {
      final page = await fetch();
      for (final item in page.items) {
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
  ) async {
    try {
      final page = await fetch();
      for (final item in page.items) {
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
  ) async {
    try {
      final page = await fetch();
      for (final card in page.items) {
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

  Future<void> _mergeFollows(Future<Paged<FollowUser>> Function() fetch) async {
    try {
      final page = await fetch();
      for (final user in page.items) {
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

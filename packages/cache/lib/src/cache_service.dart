import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 播放进度条目
class PlayProgress {
  const PlayProgress({required this.ep, required this.positionMs});

  final int ep;
  final int positionMs;
}

/// 本地持久化缓存服务：
/// - 首页快照（无网/冷启动先用上次内容）
/// - 最近搜索记录
/// - 每个作品最近观看的集数与进度
@lazySingleton
class CacheService {
  CacheService(this._prefs);

  final SharedPreferences _prefs;

  static const _homeSnapshotKey = 'hg_home_snapshot';
  static const _recentSearchKey = 'hg_recent_search';
  static const _progressPrefix = 'hg_progress_';
  static const _episodeProgressPrefix = 'hg_ep_progress_';
  static const _maxRecentSearches = 12;

  // ---------- 首页快照 ----------

  String? readHomeSnapshot() => _prefs.getString(_homeSnapshotKey);

  Future<void> writeHomeSnapshot(String json) =>
      _prefs.setString(_homeSnapshotKey, json);

  // ---------- 搜索历史 ----------

  List<String> recentSearches() =>
      List<String>.from(_prefs.getStringList(_recentSearchKey) ?? const []);

  Future<void> addRecentSearch(String keyword) async {
    final k = keyword.trim();
    if (k.isEmpty) return;
    final list = recentSearches()..removeWhere((e) => e == k);
    list.insert(0, k);
    if (list.length > _maxRecentSearches) {
      list.removeRange(_maxRecentSearches, list.length);
    }
    await _prefs.setStringList(_recentSearchKey, list);
  }

  Future<void> removeRecentSearch(String keyword) async {
    final list = recentSearches()..removeWhere((e) => e == keyword);
    await _prefs.setStringList(_recentSearchKey, list);
  }

  Future<void> clearRecentSearches() async {
    await _prefs.remove(_recentSearchKey);
  }

  // ---------- 播放进度 ----------

  PlayProgress? progressOf(String videoId) {
    final raw = _prefs.getString('$_progressPrefix$videoId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return PlayProgress(
        ep: (map['ep'] as num?)?.toInt() ?? 1,
        positionMs: (map['pos'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// 单集进度键：按作品 + 集数独立保存，避免来回滑集时用新集位置覆盖旧集进度。
  static String _episodeProgressKey(String videoId, int ep) =>
      '$_episodeProgressPrefix${videoId}_$ep';

  PlayProgress? episodeProgressOf(String videoId, int ep) {
    if (ep < 1) return null;
    final raw = _prefs.getString(_episodeProgressKey(videoId, ep));
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return PlayProgress(
        ep: ep,
        positionMs: (map['pos'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProgress(String videoId, int ep, int positionMs) =>
      saveEpisodeProgress(videoId, ep, positionMs);

  /// 写入单集进度，并同步更新「该作品最近一集」索引供 [progressOf] 使用。
  Future<void> saveEpisodeProgress(
    String videoId,
    int ep,
    int positionMs,
  ) async {
    if (positionMs < 0) positionMs = 0;
    final encoded = jsonEncode({'ep': ep, 'pos': positionMs});
    await _prefs.setString(_episodeProgressKey(videoId, ep), encoded);
    await _prefs.setString('$_progressPrefix$videoId', encoded);
  }

  /// 清除首页快照、搜索历史与全部播放进度（设置页「清除缓存」）
  Future<void> clearLocalCache() async {
    final keys = _prefs.getKeys().where(
      (k) =>
          k.startsWith(_progressPrefix) ||
          k.startsWith(_episodeProgressPrefix),
    );
    for (final key in keys) {
      await _prefs.remove(key);
    }
    await _prefs.remove(_homeSnapshotKey);
    await _prefs.remove(_recentSearchKey);
  }
}

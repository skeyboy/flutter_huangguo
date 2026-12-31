import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'episode_progress.dart';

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

  /// 读取完整单集进度（含合并元信息），兼容旧格式 `{'ep','pos'}`。
  EpisodeProgress? detailedProgressOf(String videoId, int ep) {
    if (ep < 1) return null;
    final raw = _prefs.getString(_episodeProgressKey(videoId, ep));
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final at = (map['at'] as num?)?.toInt();
      return EpisodeProgress(
        videoId: videoId,
        episode: ep,
        position: Duration(
          milliseconds: (map['pos'] as num?)?.toInt() ?? 0,
        ),
        updatedAt: at != null
            ? DateTime.fromMillisecondsSinceEpoch(at)
            : null,
        deviceId: map['device'] as String?,
        revision: (map['rev'] as num?)?.toInt(),
        placeholder: map['placeholder'] == true,
        reset: map['reset'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  PlayProgress? episodeProgressOf(String videoId, int ep) {
    final detailed = detailedProgressOf(videoId, ep);
    if (detailed == null) return null;
    return PlayProgress(ep: ep, positionMs: detailed.positionMs);
  }

  /// 扫描 [videoId] 下所有已落盘的单集进度，按集数索引返回。
  /// 仅解析合法单集键，损坏或无法识别的条目静默忽略。
  Map<int, EpisodeProgress> progressMap(String videoId) {
    final prefix = '${_episodeProgressPrefix}${videoId}_';
    final result = <int, EpisodeProgress>{};
    for (final key in _prefs.getKeys()) {
      if (!key.startsWith(prefix)) continue;
      final ep = int.tryParse(key.substring(prefix.length));
      if (ep == null || ep < 1) continue;
      final progress = detailedProgressOf(videoId, ep);
      if (progress != null) result[ep] = progress;
    }
    return result;
  }

  /// 统一续播目标：选择已落盘进度中「集数最大的有效项」，对齐「继续观看指向
  /// 集数最大的未完成集」语义；仅基于本机进度，不臆造是否已看完。
  ///
  /// - [playableEpisodes] 提供时只在其范围内选择；
  /// - 过滤 [EpisodeProgress.placeholder] 起播占位项；
  /// - 无有效项时回退到 [progressOf] 的作品级最近索引（兼容旧数据）。
  EpisodeResumeTarget? resumeTarget(
    String videoId, {
    List<int>? playableEpisodes,
  }) {
    final allowed = playableEpisodes == null ? null : playableEpisodes.toSet();
    final entries = progressMap(videoId).entries
        .where((entry) =>
            !entry.value.placeholder &&
            (allowed == null || allowed.contains(entry.key)))
        .toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    if (entries.isNotEmpty) {
      final best = entries.first.value;
      return EpisodeResumeTarget(
        ep: best.episode,
        position: best.position,
        updatedAt: best.updatedAt,
      );
    }
    final recent = progressOf(videoId);
    if (recent == null) return null;
    if (allowed != null && !allowed.contains(recent.ep)) return null;
    return EpisodeResumeTarget(
      ep: recent.ep,
      position: Duration(milliseconds: recent.positionMs),
    );
  }

  Future<EpisodeProgress> saveProgress(
    String videoId,
    int ep,
    int positionMs, {
    bool placeholder = false,
    bool reset = false,
  }) =>
      saveEpisodeProgress(
        videoId,
        ep,
        positionMs,
        placeholder: placeholder,
        reset: reset,
      );

  /// 单调合并写入单集进度，并同步更新「该作品最近一集」索引供 [progressOf] 使用。
  Future<EpisodeProgress> saveEpisodeProgress(
    String videoId,
    int ep,
    int positionMs, {
    bool placeholder = false,
    bool reset = false,
    String? deviceId,
    int? revision,
    DateTime? updatedAt,
  }) async {
    if (positionMs < 0) positionMs = 0;
    final incoming = EpisodeProgress(
      videoId: videoId,
      episode: ep,
      position: Duration(milliseconds: positionMs),
      updatedAt: updatedAt ?? DateTime.now(),
      deviceId: deviceId,
      revision: revision,
      placeholder: placeholder,
      reset: reset,
    );
    final current = detailedProgressOf(videoId, ep);
    final merged = current == null
        ? incoming.copyWith(reset: false)
        : mergeEpisodeProgress(current, incoming);
    await _prefs.setString(
      _episodeProgressKey(videoId, ep),
      _encodeProgress(merged),
    );
    // 起播占位不覆盖作品的「最近一集」真实索引，仅在没有历史时建立索引
    final recent = progressOf(videoId);
    if (!merged.placeholder || recent == null) {
      await _prefs.setString('$_progressPrefix$videoId', _encodeProgress(merged));
    }
    return merged;
  }

  static String _encodeProgress(EpisodeProgress p) => jsonEncode({
        'ep': p.episode,
        'pos': p.positionMs,
        'at': (p.updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
        if (p.deviceId != null) 'device': p.deviceId,
        if (p.revision != null) 'rev': p.revision,
        if (p.placeholder) 'placeholder': true,
      });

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

import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:hg_feed/hg_feed.dart';

import 'playback_metrics.dart';

/// 已解析的播放地址（原始 m3u8，不含本地代理前缀）。
class ResolvedEpisodeUrl {
  const ResolvedEpisodeUrl({
    required this.videoId,
    required this.episode,
    required this.url,
    required this.resolvedAt,
    this.ttl = const Duration(minutes: 3),
  });

  final String videoId;
  final int episode;
  final String url;
  final DateTime resolvedAt;
  final Duration ttl;

  bool isExpired(DateTime now) => now.difference(resolvedAt) > ttl;
}

/// 播放地址预解析缓存：把「取链」从起播/切集的同步路径上摘掉。
///
/// - 预取与播放走同一个 [resolve]，保证缓存 key 与实际消费一致；
/// - 仅缓存原始播放地址，代理映射仍由 [MediaPrefetchService.playbackUrl]
///   按当前网络状态决定，避免 Wi-Fi→蜂窝后命中失效代理地址；
/// - LRU 32 + TTL 3 分钟 + 同 key `_inflight` 合并；失败不写缓存。
class EpisodeUrlResolver {
  EpisodeUrlResolver({
    Future<String> Function(String videoId, int episode)? loader,
    void Function(String videoId, int episode)? onInvalidate,
    this.ttl = const Duration(minutes: 3),
    this.maxEntries = 32,
    this.metrics,
    DateTime Function()? now,
  })  : _loader = loader ?? _defaultLoader,
        _onInvalidate = onInvalidate ?? _defaultInvalidate,
        _now = now ?? DateTime.now;

  static final EpisodeUrlResolver instance = EpisodeUrlResolver(
    metrics: PlaybackMetricsCollector.instance,
  );

  /// 强制刷新前通知上游播放地址缓存失效（默认失效 FeedPrefetcher 缓存），
  /// 避免 resolve(forceRefresh) 仍从上游拿到同一条过期地址。
  static void _defaultInvalidate(String videoId, int episode) {
    GetIt.I<FeedPrefetcher>().invalidatePlayback(videoId, episode);
  }

  static const String cacheKeySeparator = '|';

  static String keyOf(String videoId, int episode) =>
      '$videoId$cacheKeySeparator$episode';

  final Future<String> Function(String videoId, int episode) _loader;
  final void Function(String videoId, int episode) _onInvalidate;
  final Duration ttl;
  final int maxEntries;
  final PlaybackMetricsCollector? metrics;
  final DateTime Function() _now;

  final Map<String, ResolvedEpisodeUrl> _cache = {};
  final Map<String, Future<String>> _inflight = {};

  /// 同步读取未过期的缓存地址（供起播耗时分桶判断）。
  String? peek(String videoId, int episode) {
    final key = keyOf(videoId, episode);
    final entry = _cache[key];
    if (entry == null) return null;
    if (entry.isExpired(_now())) {
      _cache.remove(key);
      return null;
    }
    _touch(key, entry);
    return entry.url;
  }

  Future<String> resolve(
    String videoId,
    int episode, {
    bool forceRefresh = false,
  }  ) async {
    final key = keyOf(videoId, episode);
    if (!forceRefresh) {
      final cached = peek(videoId, episode);
      if (cached != null && cached.isNotEmpty) {
        metrics?.recordUrlCache(true);
        return cached;
      }
    } else {
      _cache.remove(key);
    }
    final pending = _inflight[key];
    if (pending != null) return pending;

    final future = _load(videoId, episode, key, forceRefresh);
    _inflight[key] = future;
    try {
      return await future;
    } finally {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    }
  }

  /// 后台预解析下一集地址；失败静默，不污染缓存。
  Future<void> prefetch(
    String videoId,
    int episode, {
    bool Function()? shouldContinue,
  }) async {
    if (shouldContinue != null && !shouldContinue()) return;
    if (peek(videoId, episode) != null) return;
    try {
      await resolve(videoId, episode);
    } catch (_) {
      // 预取失败不影响当前播放，后续切集仍可正常解析
    }
  }

  void invalidate(String videoId, int episode) =>
      _cache.remove(keyOf(videoId, episode));

  void clear() {
    _cache.clear();
    _inflight.clear();
  }

  Future<String> _load(
    String videoId,
    int episode,
    String key,
    bool force,
  ) async {
    if (force) _onInvalidate(videoId, episode);
    final url = (await _loader(videoId, episode)).trim();
    if (url.isEmpty) throw StateError('empty playback url');
    metrics?.recordUrlCache(false);
    _touch(
      key,
      ResolvedEpisodeUrl(
        videoId: videoId,
        episode: episode,
        url: url,
        resolvedAt: _now(),
        ttl: ttl,
      ),
    );
    return url;
  }

  void _touch(String key, ResolvedEpisodeUrl entry) {
    _cache.remove(key);
    while (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = entry;
  }

  static Future<String> _defaultLoader(String videoId, int episode) async {
    final info = await GetIt.I<FeedPrefetcher>().playbackFor(videoId, episode);
    return info.url;
  }
}

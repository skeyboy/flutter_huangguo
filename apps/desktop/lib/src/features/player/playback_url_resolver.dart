import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../di_access.dart' show tryGet;

/// 桌面端播放地址解析与缓存，对齐移动端 EpisodeUrlResolver + MediaPrefetchService.playbackUrl：
///
/// - 取链走 `playback` 加密通道（dx150-edge-v1 握手 + AES-256-GCM 解密），
///   直连失败回退 Worker；与移动端共用同一套 `HuangguoRepository.playback`；
/// - 仅缓存原始 m3u8（TTL 3 分钟、LRU 32、同 key `_inflight` 合并），失败不写缓存；
///   代理映射每次按当前代理实例计算，避免端口变化或网络切换后命中失效代理地址；
/// - 所有播放地址经本地 `HgHlsProxy` 补全 Referer/UA 并重写清单 URI，
///   libmpv 后续请求（AES-128 key / init map / 分片）均回到本地代理；
/// - `forceRefresh` 会通知上游失效并清空加密会话、重测线路，用于换源恢复。
class PlaybackUrlResolver {
  PlaybackUrlResolver({
    HuangguoRepository? repository,
    Future<String> Function(String id, int ep)? loader,
    String Function(String url)? proxyMapper,
    void Function(String id, int ep)? onInvalidate,
    void Function()? onForceRefresh,
    this.ttl = const Duration(minutes: 3),
    this.maxEntries = 32,
    DateTime Function()? now,
  })  : _repository = repository,
        _loader = loader,
        _proxyMapper = proxyMapper,
        _onInvalidate = onInvalidate,
        _onForceRefresh = onForceRefresh,
        _now = now ?? DateTime.now;

  final HuangguoRepository? _repository;
  final Future<String> Function(String id, int ep)? _loader;
  final String Function(String url)? _proxyMapper;
  final void Function(String id, int ep)? _onInvalidate;
  final void Function()? _onForceRefresh;
  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _now;

  final Map<String, _ResolvedUrl> _cache = {};
  final Map<String, Future<String>> _inflight = {};

  static String keyOf(String id, int ep) => '$id|$ep';

  /// 同步读取未过期的原始播放地址。
  String? peek(String id, int ep) {
    final key = keyOf(id, ep);
    final entry = _cache[key];
    if (entry == null) return null;
    if (_now().difference(entry.resolvedAt) > ttl) {
      _cache.remove(key);
      return null;
    }
    _touch(key, entry);
    return entry.url;
  }

  /// 解析出可直接交给播放器的地址（本地代理地址）。
  Future<String> resolve(
    String id,
    int ep, {
    bool forceRefresh = false,
  }) async {
    final resolved = await resolveWithRaw(id, ep, forceRefresh: forceRefresh);
    return resolved.playable;
  }

  /// 同时返回原始清单地址与本地代理映射地址，供清晰度变体解析使用。
  Future<({String raw, String playable})> resolveWithRaw(
    String id,
    int ep, {
    bool forceRefresh = false,
  }) async {
    final raw = await resolveRaw(id, ep, forceRefresh: forceRefresh);
    return (raw: raw, playable: _toPlayableUrl(raw));
  }

  /// 把原始清单/变体地址映射为可播放地址。
  String mapToPlayable(String raw) => _toPlayableUrl(raw);

  /// 仅解析原始 m3u8 地址（缓存与单飞均在此层）。
  Future<String> resolveRaw(
    String id,
    int ep, {
    bool forceRefresh = false,
  }) async {
    final key = keyOf(id, ep);
    if (forceRefresh) {
      _cache.remove(key);
      _onInvalidate?.call(id, ep);
      _onForceRefresh?.call();
    } else {
      final cached = peek(id, ep);
      if (cached != null && cached.isNotEmpty) return cached;
    }
    final pending = _inflight[key];
    if (pending != null) return pending;

    final future = _load(id, ep, key);
    _inflight[key] = future;
    try {
      return await future;
    } finally {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    }
  }

  /// 后台预热下一集地址；失败静默，不污染缓存。
  Future<void> prefetch(
    String id,
    int ep, {
    bool Function()? shouldContinue,
  }) async {
    if (shouldContinue != null && !shouldContinue()) return;
    if (peek(id, ep) != null) return;
    try {
      await resolveRaw(id, ep);
    } catch (_) {}
  }

  void invalidate(String id, int ep) => _cache.remove(keyOf(id, ep));

  void clear() {
    _cache.clear();
    _inflight.clear();
  }

  Future<String> _load(String id, int ep, String key) async {
    final raw = ((_loader != null
            ? await _loader(id, ep)
            : await _loadFromRepository(id, ep))
        .trim());
    if (raw.isEmpty) throw StateError('empty playback url');
    _touch(key, _ResolvedUrl(url: raw, resolvedAt: _now()));
    return raw;
  }

  /// 与移动端一致的加密通道取链 + Worker 回退。
  Future<String> _loadFromRepository(String id, int ep) async {
    final repo = _repository ?? tryGet<HuangguoRepository>();
    if (repo == null) {
      throw StateError('HuangguoRepository 未注册，无法解析播放地址');
    }
    try {
      return (await repo.playback(id, ep)).url.trim();
    } catch (e) {
      debugPrint('[desktop player] playback direct failed, try worker: $e');
      try {
        final data = await repo.playbackViaWorker(id, ep);
        final streams = data['streams'] as Map<String, dynamic>?;
        return ((streams?['main'] as String?) ??
                (data['url'] as String?) ??
                '')
            .trim();
      } catch (fallbackError) {
        throw StateError('播放地址解析失败：$e；worker 回退：$fallbackError');
      }
    }
  }

  String _toPlayableUrl(String raw) {
    final mapper = _proxyMapper;
    if (mapper != null) return mapper(raw);
    final proxy = tryGet<HgHlsProxy>();
    if (proxy != null && proxy.isRunning) return proxy.proxyUrlFor(raw);
    return raw;
  }

  void _touch(String key, _ResolvedUrl entry) {
    _cache.remove(key);
    while (_cache.length >= maxEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = entry;
  }

  /// 换源：清理加密会话与线路探测缓存，保证下一次取链重新握手。
  static void invalidateEdgeSessions() {
    try {
      tryGet<EdgeClient>()?.clearSessions();
    } catch (_) {}
    try {
      final reprobe = tryGet<EndpointResolver>()?.forceReprobe();
      if (reprobe != null) unawaited(reprobe.catchError((_) => ''));
    } catch (_) {}
  }
}

class _ResolvedUrl {
  const _ResolvedUrl({required this.url, required this.resolvedAt});

  final String url;
  final DateTime resolvedAt;
}

import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:injectable/injectable.dart';

/// 刷短剧信息流预取服务：
/// - App 启动时预取推荐首屏（列表 + 第一条播放地址），进入「刷短剧」秒开；
/// - 播放地址按 `videoId:ep` 做小容量 LRU 缓存，滑动/连播时避免重复解析。
@lazySingleton
class FeedPrefetcher {
  FeedPrefetcher(this._repo);

  final HuangguoRepository _repo;

  Paged<VideoCard>? _firstPage;
  bool _warmed = false;
  final Map<String, PlaybackInfo> _playbackCache = {};
  static const _maxCache = 8;

  Paged<VideoCard>? get cachedFirstPage => _firstPage;

  /// 启动预取（幂等，失败静默，不阻塞启动）
  Future<void> warmUp() async {
    if (_warmed) return;
    _warmed = true;
    try {
      _firstPage ??= await _repo.recommends(1);
    } catch (_) {
      _warmed = false;
    }
    try {
      final first = _firstPage?.items.isNotEmpty == true
          ? _firstPage!.items.first
          : null;
      if (first != null) {
        await playbackFor(first.id, 1);
      }
    } catch (_) {
      // 首条播放地址预取失败不影响后续滑动时按需解析
    }
  }

  PlaybackInfo? peekPlayback(String videoId, int ep) =>
      _playbackCache['$videoId:$ep'];

  Future<PlaybackInfo> playbackFor(String videoId, int ep) async {
    final key = '$videoId:$ep';
    final hit = _playbackCache[key];
    if (hit != null && hit.url.isNotEmpty) return hit;
    final info = await _repo.playback(videoId, ep);
    if (_playbackCache.length >= _maxCache) {
      _playbackCache.remove(_playbackCache.keys.first);
    }
    _playbackCache[key] = info;
    return info;
  }

  /// 预取某一集的播放地址（不抛出）
  Future<void> prefetchPlayback(String videoId, int ep) async {
    try {
      await playbackFor(videoId, ep);
    } catch (_) {}
  }
}

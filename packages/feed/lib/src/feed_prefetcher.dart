import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:injectable/injectable.dart';

/// 刷短剧信息流预取服务：
/// - App 启动时预取推荐首屏（列表 + 第一条播放地址），进入「刷短剧」秒开；
/// - 播放地址按 `videoId:ep` 做小容量 LRU 缓存，滑动/连播时避免重复解析；
/// - 详情（含收藏/点赞/评论计数、集数列表）、作者资料、评论首页各自做 LRU
///   缓存并在请求维度去重；失败不写入缓存，后续触发可重试；
/// - [prefetchVideoData] 一次预取「后续视频」所需的非媒体数据，媒体本身
///   （HLS 清单/分片缓存）由 App 层的媒体预取服务负责，避免 feed 依赖播放层。
@lazySingleton
class FeedPrefetcher {
  FeedPrefetcher(this._repo);

  final HuangguoRepository _repo;

  static const int _maxPlaybackCache = 8;
  static const int _maxDetailCache = 12;
  static const int _maxCommentsCache = 8;
  static const int _maxAuthorCache = 8;

  Paged<VideoCard>? _firstPage;
  bool _warmed = false;

  final Map<String, PlaybackInfo> _playbackCache = {};
  final Map<String, VideoDetail> _detailCache = {};
  final Map<String, Paged<CommentItem>> _commentsCache = {};
  final Map<String, AuthorProfile> _authorCache = {};

  /// 进行中的请求去重（同一 key 并发只发一次网络请求）。
  final Map<String, Future<dynamic>> _inflight = {};

  Paged<VideoCard>? get cachedFirstPage => _firstPage;

  /// 启动预取（幂等，失败静默，不阻塞启动）
  Future<void> warmUp() async {
    if (_warmed) return;
    _warmed = true;
    try {
      _firstPage ??= await _repo.feed(1);
    } catch (_) {
      _warmed = false;
    }
    final first = _firstPage?.items.isNotEmpty == true
        ? _firstPage!.items.first
        : null;
    if (first == null) return;
    try {
      await playbackFor(first.id, 1);
    } catch (_) {
      // 首条播放地址预取失败不影响后续滑动时按需解析
    }
    // 详情/互动计数/评论首页/作者与首条播放地址一起预热（封面由调用方另行预热）
    try {
      await prefetchVideoData(videoId: first.id, ep: 1);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 通用 LRU / 去重
  // ---------------------------------------------------------------------------

  static void _putLru<K, V>(Map<K, V> map, K key, V value, int max) {
    map.remove(key);
    while (map.length >= max) {
      map.remove(map.keys.first);
    }
    map[key] = value;
  }

  static V? _touch<K, V>(Map<K, V> map, K key) {
    final value = map.remove(key);
    if (value != null) map[key] = value;
    return value;
  }

  Future<T> _dedup<T>(String key, Future<T> Function() task) async {
    final existing = _inflight[key];
    if (existing != null) return (await existing) as T;
    final future = task();
    _inflight[key] = future;
    try {
      return await future;
    } finally {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    }
  }

  // ---------------------------------------------------------------------------
  // 播放地址
  // ---------------------------------------------------------------------------

  PlaybackInfo? peekPlayback(String videoId, int ep) =>
      _playbackCache['$videoId:$ep'];

  Future<PlaybackInfo> playbackFor(String videoId, int ep) async {
    final key = '$videoId:$ep';
    final hit = _playbackCache[key];
    if (hit != null && hit.url.isNotEmpty) {
      _playbackCache.remove(key);
      _playbackCache[key] = hit;
      return hit;
    }
    return _dedup('playback:$key', () async {
      final info = await _repo.playback(videoId, ep);
      _putLru(_playbackCache, key, info, _maxPlaybackCache);
      return info;
    });
  }

  /// 预取某一集的播放地址（不抛出）
  Future<void> prefetchPlayback(String videoId, int ep) async {
    try {
      await playbackFor(videoId, ep);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // 详情 / 评论 / 作者
  // ---------------------------------------------------------------------------

  VideoDetail? cachedDetail(String videoId) => _touch(_detailCache, videoId);

  Future<VideoDetail> detailFor(String videoId) async {
    final hit = cachedDetail(videoId);
    if (hit != null) return hit;
    return _dedup('detail:$videoId', () async {
      final detail = await _repo.detail(videoId);
      _putLru(_detailCache, videoId, detail, _maxDetailCache);
      return detail;
    });
  }

  /// 预取详情（收藏/点赞/评论计数、作者、集数列表）；失败静默，可重试。
  Future<void> prefetchDetail(String videoId) async {
    try {
      await detailFor(videoId);
    } catch (_) {}
  }

  /// 评论弹窗首页缓存（与 [CommentSheet] 共用，`size` 固定 20）。
  Paged<CommentItem>? cachedComments(String videoId) =>
      _touch(_commentsCache, videoId);

  /// 评论列表：page == 1 时读写首页缓存；其余分页按需直连。
  Future<Paged<CommentItem>> commentsFor(
    String videoId, {
    int page = 1,
    int size = 20,
  }) async {
    if (page == 1) {
      final hit = cachedComments(videoId);
      if (hit != null) return hit;
    }
    return _dedup('comments:$videoId:$page:$size', () async {
      final result = await _repo.comments(videoId, page, size: size);
      if (page == 1) {
        _putLru(_commentsCache, videoId, result, _maxCommentsCache);
      }
      return result;
    });
  }

  /// 发表评论后失效首页缓存，让弹窗重新拉取最新列表。
  void invalidateComments(String videoId) {
    _commentsCache.remove(videoId);
  }

  AuthorProfile? cachedAuthor(String uid) => _touch(_authorCache, uid);

  Future<AuthorProfile> authorFor(String uid) async {
    final hit = cachedAuthor(uid);
    if (hit != null) return hit;
    return _dedup('author:$uid', () async {
      final profile = await _repo.author(uid);
      _putLru(_authorCache, uid, profile, _maxAuthorCache);
      return profile;
    });
  }

  // ---------------------------------------------------------------------------
  // 组合预取（非媒体部分）
  // ---------------------------------------------------------------------------

  /// 预取一个视频（某集）所需的非媒体数据，全部 best-effort 不抛出：
  /// 1. 详情（收藏/点赞/评论计数、集数、作者信息）；
  /// 2. 评论首页（与评论弹窗共用缓存）；
  /// 3. 作者资料（补头像）；
  /// 4. 播放地址（沿用播放地址缓存）；
  /// 5. 封面图（通过 [warmCover] 回调写入 App 层封面缓存，避免 feed 反向依赖）。
  ///
  /// [resolveCover] 用于把相对封面路径补全为 CDN 绝对地址（由 App 层传入）。
  /// [shouldContinue] 返回 false 时尽快跳过后续请求（切页/取消预取）。
  Future<void> prefetchVideoData({
    required String videoId,
    required int ep,
    String? coverUrl,
    int commentPageSize = 20,
    Future<void> Function(String url)? warmCover,
    String Function(String raw)? resolveCover,
    bool Function()? shouldContinue,
  }) async {
    bool alive() => shouldContinue == null || shouldContinue();
    String normalize(String raw) {
      final s = raw.trim();
      if (s.isEmpty) return '';
      return resolveCover == null ? s : resolveCover(s);
    }

    VideoDetail? detail;
    try {
      detail = await detailFor(videoId);
    } catch (_) {}
    if (!alive()) return;

    if (commentPageSize > 0) {
      try {
        await commentsFor(videoId, page: 1, size: commentPageSize);
      } catch (_) {}
    }
    if (!alive()) return;

    String? authorAvatar;
    final uid = detail?.authorId;
    if (uid != null && uid > 0) {
      try {
        final profile = await authorFor('$uid');
        final avatar = profile.avatar?.trim() ?? '';
        if (avatar.isNotEmpty) authorAvatar = avatar;
      } catch (_) {}
    }
    if (!alive()) return;

    try {
      await playbackFor(videoId, ep);
    } catch (_) {}
    if (!alive()) return;

    if (warmCover == null) return;
    final covers = <String>{};
    void addCover(String? raw) {
      if (raw == null) return;
      final url = normalize(raw);
      if (url.isNotEmpty) covers.add(url);
    }

    addCover(coverUrl);
    addCover(detail?.cover);
    addCover(detail?.authorAvatar);
    addCover(authorAvatar);
    for (final url in covers) {
      if (!alive()) return;
      try {
        await warmCover(url);
      } catch (_) {}
    }
  }
}

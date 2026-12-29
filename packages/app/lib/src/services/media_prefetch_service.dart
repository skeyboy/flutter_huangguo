import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_player/hg_player.dart';
import 'package:path_provider/path_provider.dart';

import '../widgets/cover_provider.dart';
import 'playback_metrics.dart';

typedef WifiChecker = Future<bool> Function();
typedef NetworkChecker = Future<PrefetchNetwork> Function();
typedef CoverWarmup = Future<void> Function(String url);

/// 当前网络类型（用于自适应媒体预热深度）。
enum PrefetchNetwork { wifi, cellular, offline }

/// 媒体预热策略（纯逻辑，可单测）：
/// - Wi-Fi：完整预热，最多 [wifiMaxSegments] 个分片（约 40s 内容）；
/// - 蜂窝：仅当前集（priority 0）与紧随其后的下一集（priority 1）做轻量预热，
///   最多 [cellularMaxSegments] 个分片，避免弱网/计费流量下无效消耗；
/// - 离线：不预取媒体。
class PlaybackPrefetchPolicy {
  const PlaybackPrefetchPolicy._();

  static const int wifiMaxSegments = 8;
  static const int cellularMaxSegments = 2;
  static const int cellularMaxPriority = 1;

  /// 返回实际应预取的分片数；0 表示跳过媒体预热。
  static int mediaSegments({
    required PrefetchNetwork network,
    required int priority,
    required int requested,
  }) {
    if (requested <= 0) return 0;
    switch (network) {
      case PrefetchNetwork.wifi:
        return requested.clamp(1, wifiMaxSegments);
      case PrefetchNetwork.cellular:
        if (priority > cellularMaxPriority) return 0;
        return requested.clamp(1, cellularMaxSegments);
      case PrefetchNetwork.offline:
        return 0;
    }
  }

  /// 是否为该网络启动本地 HLS 代理（蜂窝下仅在确实完成预热后才让播放走代理）。
  static bool allowProxy(PrefetchNetwork network) =>
      network != PrefetchNetwork.offline;
}

/// 刷短剧 / 视频播放的预加载协调服务（App 层，负责网络判定与两层预取的编排）：
///
/// 1. **非媒体数据**（始终执行，失败静默可重试）：委托 [FeedPrefetcher] 缓存
///    详情（收藏/点赞/评论计数等）、评论首页、作者资料、播放地址，并通过
///    [HgCoverStore] 预热封面图；
/// 2. **视频媒体本身**（网络自适应，见 [PlaybackPrefetchPolicy]）：通过
///    [HgHlsProxy] 把 HLS 清单、AES-128 key、init map 与前若干分片写入本地
///    磁盘缓存；播放时把地址替换为本地回环代理地址，libmpv 的请求会直接命中
///    预取缓存。Wi-Fi 下完整预热（最多 8 片），蜂窝下仅对当前/下一集做轻量
///    预热（最多 2 片），离线不预热；蜂窝下未预热的地址保持直连。
///
/// 任务策略：
/// - 媒体预取串行排队，最多保留 2 个待处理任务，超出丢弃最旧任务；
/// - 同一地址去重（进行中/已完成不重复抓取），失败后短暂退避允许后续重试；
/// - 通过 `shouldContinue` 在切页/切集/退出时取消过期任务（分片间检查）；
/// - 预取命中/流量写入 [PlaybackMetricsCollector] 周期指标。
class MediaPrefetchService {
  MediaPrefetchService({
    FeedPrefetcher? feed,
    WifiChecker? wifiChecker,
    NetworkChecker? networkChecker,
    Future<Directory> Function()? cacheDirProvider,
    HgHlsProxy Function(Directory dir)? proxyFactory,
    CoverWarmup? coverWarmup,
  }) : _feedOverride = feed,
       _wifiChecker = wifiChecker,
       _networkChecker = networkChecker,
       _cacheDirProvider = cacheDirProvider,
       _proxyFactory = proxyFactory,
       _coverWarmup = coverWarmup;

  final FeedPrefetcher? _feedOverride;
  final WifiChecker? _wifiChecker;
  final NetworkChecker? _networkChecker;
  final Future<Directory> Function()? _cacheDirProvider;
  final HgHlsProxy Function(Directory dir)? _proxyFactory;
  final CoverWarmup? _coverWarmup;

  /// 每个待预取视频最多缓存的 HLS 分片数（按 5 秒分片约 40 秒内容，覆盖
  /// 60–90 秒短剧单集的一半左右），仅在 Wi-Fi 下预取，且受代理 48MB 磁盘上限约束。
  static const int defaultMaxSegments = 8;

  /// 媒体预取队列上限（对应当前 + 后续 1~2 个视频/集）。
  static const int _maxQueuedMedia = 2;

  static const int _maxDoneKeys = 32;
  static const int _maxPlayUrlEntries = 16;

  HgHlsProxy? _proxy;
  Future<HgHlsProxy?>? _proxyStarting;
  bool _disposed = false;

  final Map<String, String> _playUrls = {};

  /// 已实际发起/完成过媒体预热的原始播放地址；蜂窝网络下仅这些地址走本地代理，
  /// 未预热的地址保持直连，避免弱网/无预取时多一跳本地代理开销。
  final Set<String> _prewarmedUrls = {};
  final Set<String> _mediaDone = {};
  final Map<String, _MediaTask> _activeMedia = {};
  final Map<String, DateTime> _retryAfter = {};
  final List<_MediaTask> _mediaQueue = [];
  bool _draining = false;
  int _mediaSeq = 0;

  FeedPrefetcher get _feed => _feedOverride ?? GetIt.I<FeedPrefetcher>();

  Future<PrefetchNetwork> _currentNetwork() async {
    try {
      final checker = _networkChecker;
      if (checker != null) return await checker();
      final wifi = _wifiChecker;
      if (wifi != null) {
        return await wifi()
            ? PrefetchNetwork.wifi
            : PrefetchNetwork.cellular;
      }
      return await _defaultNetworkCheck();
    } catch (_) {
      return PrefetchNetwork.offline;
    }
  }

  static Future<PrefetchNetwork> _defaultNetworkCheck() async {
    final results = await Connectivity().checkConnectivity();
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return PrefetchNetwork.wifi;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return PrefetchNetwork.cellular;
    }
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return PrefetchNetwork.offline;
    }
    return PrefetchNetwork.cellular;
  }

  // ---------------------------------------------------------------------------
  // 播放地址：Wi-Fi 下走本地缓存代理，其余情况直连
  // ---------------------------------------------------------------------------

  /// 把播放地址转换为实际给播放器使用的地址。
  ///
  /// - Wi-Fi：返回本地代理地址（命中预取缓存并顺带缓存未预取部分）；
  /// - 蜂窝：仅对已做过媒体预热的地址走代理（让预热分片真正被消费），其余直连；
  /// - 离线或代理启动失败：返回原始地址，保证播放可用性不受预取影响。
  Future<String> playbackUrl(String originUrl) async {
    final raw = originUrl.trim();
    if (raw.isEmpty || !_isHttp(raw) || _disposed) return raw;
    // 必须先判定网络再读缓存：网络切换后不能继续错误复用代理地址。
    final network = await _currentNetwork();
    if (network == PrefetchNetwork.offline) {
      _playUrls.remove(raw);
      return raw;
    }
    if (network == PrefetchNetwork.cellular &&
        !_prewarmedUrls.contains(raw)) {
      _playUrls.remove(raw);
      return raw;
    }
    final cached = _playUrls[raw];
    if (cached != null) {
      // 命中缓存时移到末尾维持 LRU
      _playUrls.remove(raw);
      _playUrls[raw] = cached;
      return cached;
    }
    final proxy = await _ensureProxy();
    if (proxy == null || !proxy.isRunning) return raw;
    final proxied = proxy.proxyUrlFor(raw);
    if (proxied == raw) return raw;
    _putBounded(_playUrls, raw, proxied, _maxPlayUrlEntries);
    return proxied;
  }

  static bool _isHttp(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static void _putBounded(
    Map<String, String> map,
    String key,
    String value,
    int max,
  ) {
    map.remove(key);
    while (map.length >= max) {
      map.remove(map.keys.first);
    }
    map[key] = value;
  }

  // ---------------------------------------------------------------------------
  // 预取入口
  // ---------------------------------------------------------------------------

  /// 预取某个视频（某集）的后续数据，供滑动/连播/自动连播前提前准备。
  ///
  /// - 详情/互动计数/评论首页/作者/播放地址/封面：始终执行（低流量、小体积）；
  /// - 视频媒体（HLS 清单 + 前 [maxSegments] 个分片）：仅 Wi-Fi 下执行；
  /// - [priority] 越小越紧急（当前 > 后续 1 > 后续 2），队列满时优先保留紧急任务；
  /// - [coverUrl] 可传相对路径，[resolveCover] 负责补全 CDN；[shouldContinue]
  ///   返回 false（如已切页/退出）时尽快中止。
  ///
  /// 元数据预取与媒体预取并行：媒体只依赖播放地址，不再等待评论/作者/封面
  /// 全部完成，切页时本地代理缓存能更早写入。
  Future<void> prefetchVideo({
    required String videoId,
    required int ep,
    String? coverUrl,
    String Function(String raw)? resolveCover,
    int maxSegments = defaultMaxSegments,
    int priority = 1,
    bool Function()? shouldContinue,
  }) async {
    if (_disposed || ep < 1) return;
    bool alive() => shouldContinue == null || shouldContinue();
    if (!alive()) return;

    final feed = _feed;
    final warmCover = _coverWarmup ?? HgCoverStore.cachedFile;
    final metadataTask = () async {
      try {
        await feed.prefetchVideoData(
          videoId: videoId,
          ep: ep,
          coverUrl: coverUrl,
          resolveCover: resolveCover,
          warmCover: warmCover,
          shouldContinue: shouldContinue,
        );
      } catch (_) {
        // 元数据预取失败不阻断媒体预取
      }
    }();
    unawaited(metadataTask);

    // 提前启动本地代理（幂等），避免切页调用 playbackUrl 时再等待服务启动
    final network = await _currentNetwork();
    if (!alive() || _disposed) {
      await metadataTask;
      return;
    }
    // 自适应预热深度：Wi-Fi 完整预热，蜂窝仅当前/下一集轻量预热，离线跳过
    final segments = PlaybackPrefetchPolicy.mediaSegments(
      network: network,
      priority: priority,
      requested: maxSegments,
    );
    if (segments <= 0 || !PlaybackPrefetchPolicy.allowProxy(network)) {
      await metadataTask;
      return;
    }
    unawaited(_ensureProxy());
    if (!alive() || _disposed) {
      await metadataTask;
      return;
    }

    String? playbackUrl;
    try {
      final cached = feed.peekPlayback(videoId, ep);
      final info = cached ?? await feed.playbackFor(videoId, ep);
      playbackUrl = info.url.trim();
    } catch (_) {
      await metadataTask;
      return;
    }
    if (playbackUrl.isEmpty || !alive()) {
      await metadataTask;
      return;
    }
    // 预登记代理地址：切页起播时无需再等待代理启动/计算
    final proxy = await _ensureProxy();
    if (proxy != null && proxy.isRunning && alive()) {
      _prewarmedUrls.add(playbackUrl);
      if (_prewarmedUrls.length > _maxDoneKeys) {
        _prewarmedUrls.remove(_prewarmedUrls.first);
      }
      _putBounded(
        _playUrls,
        playbackUrl,
        proxy.proxyUrlFor(playbackUrl),
        _maxPlayUrlEntries,
      );
    }
    if (!alive() || _disposed) {
      await metadataTask;
      return;
    }
    await _enqueueMedia(
      playbackUrl,
      maxSegments: segments,
      priority: priority,
      shouldContinue: shouldContinue,
    );
    await metadataTask;
  }

  // ---------------------------------------------------------------------------
  // 媒体预取队列
  // ---------------------------------------------------------------------------

  Future<void> _enqueueMedia(
    String url, {
    required int maxSegments,
    int priority = 1,
    bool Function()? shouldContinue,
  }) {
    if (_disposed) return Future<void>.value();

    // 同一 URL 已排队/正在执行时合并为最新意图：更新取消回调、紧急程度与
    // 分片上限，不丢弃新页面的有效请求（旧 epoch 任务取消后也能继续完成新请求）。
    final active = _activeMedia[url];
    if (active != null) {
      active
        ..maxSegments = maxSegments > active.maxSegments
            ? maxSegments
            : active.maxSegments
        ..shouldContinue = shouldContinue;
      if (priority < active.priority) {
        active.priority = priority;
        _sortMediaQueue();
      }
      final waiter = Completer<void>();
      active.waiters.add(waiter);
      return waiter.future;
    }

    if (_mediaDone.contains(url)) {
      return Future<void>.value();
    }
    final retryAt = _retryAfter[url];
    if (retryAt != null && DateTime.now().isBefore(retryAt)) {
      return Future<void>.value();
    }
    final completer = Completer<void>();
    final task = _MediaTask(
      url: url,
      maxSegments: maxSegments,
      priority: priority,
      seq: _mediaSeq++,
      shouldContinue: shouldContinue,
      waiters: [completer],
    );
    _activeMedia[url] = task;
    _mediaQueue.add(task);
    _sortMediaQueue();
    // 只保留最近 2 个待处理任务；超出时丢弃最不紧急（优先级数值最大）的任务，
    // 避免切页/片尾预取把当前页与紧随其后的视频挤出队列。
    while (_mediaQueue.length > _maxQueuedMedia) {
      final dropped = _mediaQueue.removeLast();
      if (identical(_activeMedia[dropped.url], dropped)) {
        _activeMedia.remove(dropped.url);
      }
      for (final waiter in dropped.waiters) {
        if (!waiter.isCompleted) waiter.complete();
      }
    }
    unawaited(_drainMediaQueue());
    return completer.future;
  }

  /// 按「优先级升序、同优先级先到先得」维护待处理队列，队首最紧急。
  void _sortMediaQueue() {
    _mediaQueue.sort((a, b) {
      final byPriority = a.priority.compareTo(b.priority);
      return byPriority != 0 ? byPriority : a.seq.compareTo(b.seq);
    });
  }

  Future<void> _drainMediaQueue() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_mediaQueue.isNotEmpty && !_disposed) {
        final task = _mediaQueue.removeAt(0);
        var ok = false;
        bool alive() =>
            !_disposed && _alive(() => task.shouldContinue?.call() ?? true);
        try {
          if (alive()) {
            final proxy = await _ensureProxy();
            if (proxy != null && alive()) {
              final result = await proxy.prefetch(
                task.url,
                maxSegments: task.maxSegments,
                shouldContinue: alive,
              );
              PlaybackMetricsCollector.instance.recordMediaPrefetch(
                attempted: result.attempted,
                cacheHits: result.cacheHits,
                bytesFetched: result.bytesFetched,
              );
              // complete 仅代表完整成功；部分失败/中止不标记 done，
              // 以便后续请求复用已缓存资源并只补抓缺失项。
              ok = result.complete;
            }
          }
        } catch (_) {
          ok = false;
        }
        if (identical(_activeMedia[task.url], task)) {
          _activeMedia.remove(task.url);
        }
        final stillWanted = alive();
        if (ok && stillWanted) {
          _mediaDone.add(task.url);
          while (_mediaDone.length > _maxDoneKeys) {
            _mediaDone.remove(_mediaDone.first);
          }
          _retryAfter.remove(task.url);
        } else if (stillWanted) {
          // 失败（含部分分片失败）允许后续触发重试，短暂退避避免持续打网络
          _retryAfter[task.url] = DateTime.now().add(
            const Duration(seconds: 8),
          );
          while (_retryAfter.length > _maxDoneKeys) {
            _retryAfter.remove(_retryAfter.keys.first);
          }
        }
        for (final waiter in task.waiters) {
          if (!waiter.isCompleted) waiter.complete();
        }
      }
    } finally {
      _draining = false;
    }
    // 执行期间若又有新任务入队（例如 finally 前同步追加），确保不会滞留。
    if (_mediaQueue.isNotEmpty && !_disposed) {
      unawaited(_drainMediaQueue());
    }
  }

  static bool _alive(bool Function()? shouldContinue) =>
      shouldContinue == null || shouldContinue();

  // ---------------------------------------------------------------------------
  // 代理生命周期
  // ---------------------------------------------------------------------------

  Future<HgHlsProxy?> _ensureProxy() async {
    if (_disposed) return null;
    final existing = _proxy;
    if (existing != null && existing.isRunning) return existing;
    final starting = _proxyStarting;
    if (starting != null) return starting;
    final future = () async {
      try {
        final dir = await (_cacheDirProvider ?? _defaultCacheDir)();
        final factory =
            _proxyFactory ?? (Directory d) => HgHlsProxy(cacheDir: d);
        final proxy = factory(dir);
        await proxy.start();
        if (_disposed) {
          await proxy.dispose();
          return null;
        }
        _proxy = proxy;
        return proxy;
      } catch (_) {
        return null;
      }
    }();
    _proxyStarting = future;
    try {
      return await future;
    } finally {
      if (identical(_proxyStarting, future)) _proxyStarting = null;
    }
  }

  static Future<Directory> _defaultCacheDir() async {
    final tmp = await getTemporaryDirectory();
    return Directory('${tmp.path}/hg_hls_cache');
  }

  /// 释放本地代理（应用退出/测试用）。服务实例本身可被丢弃。
  Future<void> dispose() async {
    _disposed = true;
    for (final task in _mediaQueue) {
      for (final waiter in task.waiters) {
        if (!waiter.isCompleted) waiter.complete();
      }
    }
    _mediaQueue.clear();
    for (final task in _activeMedia.values) {
      for (final waiter in task.waiters) {
        if (!waiter.isCompleted) waiter.complete();
      }
    }
    _activeMedia.clear();
    final proxy = _proxy;
    _proxy = null;
    _proxyStarting = null;
    _playUrls.clear();
    _prewarmedUrls.clear();
    if (proxy != null) {
      try {
        await proxy.dispose();
      } catch (_) {}
    }
  }
}

class _MediaTask {
  _MediaTask({
    required this.url,
    required this.maxSegments,
    required this.priority,
    required this.seq,
    required this.shouldContinue,
    required this.waiters,
  });

  final String url;
  int maxSegments;

  /// 数值越小越紧急（0 当前/即将播放，1 后续 1，2 后续 2）。
  int priority;

  /// 入队序号，同优先级按先到先处理。
  final int seq;
  bool Function()? shouldContinue;
  final List<Completer<void>> waiters;
}

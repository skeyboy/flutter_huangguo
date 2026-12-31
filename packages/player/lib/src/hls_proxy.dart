import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'quality_variants.dart';

/// HLS 播放清单（m3u8）解析与重写工具。
///
/// 所有函数都是纯函数/纯 IO 无关逻辑，便于单元测试：
/// - [looksLike] 判断响应是否为 m3u8；
/// - [rewrite] 把清单中的分片、密钥、init map、子清单 URI 重写到本地代理；
/// - [variants] / [selectVariants] 供预取覆盖自适应码率的不同变体；
/// - [keysAndMap] / [segmentUris] / [resources] 提取要提前缓存的资源。
class HlsPlaylist {
  const HlsPlaylist._();

  static final RegExp _uriAttr = RegExp(r'URI="([^"]*)"');
  static final RegExp _bandwidth = RegExp(r'BANDWIDTH=(\d+)');

  /// 文本是否像 m3u8 清单。
  static bool looksLike(String text) => text.trimLeft().startsWith('#EXTM3U');

  /// 是否为 master 子清单（含多码率变体）。
  static bool isMaster(String text) => text.contains('#EXT-X-STREAM-INF');

  static String? resolveHttp(Uri base, String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;
    final abs = parsed.hasScheme ? parsed : base.resolveUri(parsed);
    if (abs.scheme != 'http' && abs.scheme != 'https') return null;
    if (abs.host.isEmpty) return null;
    return abs.toString();
  }

  /// 把清单里的所有 URI 重写为 `toProxyUrl(原始绝对地址)`。
  ///
  /// - 普通行：媒体分片 / 子清单地址；
  /// - `#EXT-X-*` 标签中的 `URI="..."`：AES-128 密钥、`EXT-X-MAP`、
  ///   `EXT-X-MEDIA`、`EXT-X-I-FRAME-STREAM-INF` 等；
  /// - 非 http(s)（如 `skd://`、`data:`）保持原样。
  static String rewrite(
    String playlist,
    Uri playlistUri,
    String Function(String absoluteUrl) toProxyUrl,
  ) {
    final out = StringBuffer();
    final lines = playlist.split('\n');
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i];
      final hadCr = line.endsWith('\r');
      if (hadCr) line = line.substring(0, line.length - 1);
      var rewritten = line;
      final trimmed = line.trim();
      if (trimmed.isNotEmpty && !trimmed.startsWith('#')) {
        final abs = resolveHttp(playlistUri, trimmed);
        if (abs != null)
          rewritten = line.replaceFirst(trimmed, toProxyUrl(abs));
      } else if (trimmed.startsWith('#EXT')) {
        rewritten = line.replaceAllMapped(_uriAttr, (m) {
          final abs = resolveHttp(playlistUri, m.group(1) ?? '');
          if (abs == null) return m.group(0) ?? '';
          return 'URI="${toProxyUrl(abs)}"';
        });
      }
      out.write(rewritten);
      if (hadCr) out.write('\r');
      if (i != lines.length - 1) out.write('\n');
    }
    return out.toString();
  }

  /// master 清单的变体列表，按 BANDWIDTH 从高到低排序。
  static List<({Uri uri, int bandwidth})> variants(
    String playlist,
    Uri playlistUri,
  ) {
    final result = <({Uri uri, int bandwidth})>[];
    var bandwidth = 0;
    var expectUri = false;
    for (final raw in playlist.split('\n')) {
      final line = raw.trim();
      if (line.startsWith('#EXT-X-STREAM-INF')) {
        final m = _bandwidth.firstMatch(line);
        bandwidth = int.tryParse(m?.group(1) ?? '') ?? 0;
        expectUri = true;
        continue;
      }
      if (!expectUri) continue;
      if (line.isEmpty || line.startsWith('#')) continue;
      final abs = resolveHttp(playlistUri, line);
      if (abs != null) {
        result.add((uri: Uri.parse(abs), bandwidth: bandwidth));
      }
      expectUri = false;
      bandwidth = 0;
    }
    result.sort((a, b) => b.bandwidth.compareTo(a.bandwidth));
    return result;
  }

  /// 从变体列表中选出最多 [max] 个要预取清单的变体：
  /// 总是包含最高与最低码率，并在其间均匀取样，避免 libmpv 选择低码率时
  /// 清单/分片没有预取。
  static List<Uri> selectVariants(
    List<({Uri uri, int bandwidth})> variants,
    int max,
  ) {
    if (variants.isEmpty || max <= 0) return const [];
    if (variants.length <= max) {
      return variants.map((v) => v.uri).toList();
    }
    if (max == 1) return [variants.first.uri];
    final indexes = <int>{0, variants.length - 1};
    for (var i = 1; i < max - 1; i++) {
      final idx = ((variants.length - 1) * i / (max - 1)).round();
      indexes.add(idx.clamp(0, variants.length - 1));
    }
    final sorted = indexes.toList()..sort();
    return [for (final i in sorted) variants[i].uri];
  }

  /// 清单里的密钥 / init map（`EXT-X-KEY` / `EXT-X-SESSION-KEY` / `EXT-X-MAP`）。
  static List<Uri> keysAndMap(String playlist, Uri playlistUri) {
    final result = <Uri>[];
    final seen = <String>{};
    for (final raw in playlist.split('\n')) {
      final line = raw.trim();
      if (!line.startsWith('#EXT-X-KEY') &&
          !line.startsWith('#EXT-X-SESSION-KEY') &&
          !line.startsWith('#EXT-X-MAP')) {
        continue;
      }
      final m = _uriAttr.firstMatch(line);
      if (m == null) continue;
      final abs = resolveHttp(playlistUri, m.group(1) ?? '');
      if (abs != null && seen.add(abs)) result.add(Uri.parse(abs));
    }
    return result;
  }

  /// 媒体分片地址（按清单顺序，最多 [maxSegments] 个）。
  static List<Uri> segmentUris(
    String playlist,
    Uri playlistUri, {
    int maxSegments = 3,
  }) {
    final result = <Uri>[];
    final seen = <String>{};
    var segments = 0;
    for (final raw in playlist.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (segments >= maxSegments) break;
      final abs = resolveHttp(playlistUri, line);
      if (abs != null && seen.add(abs)) result.add(Uri.parse(abs));
      segments++;
    }
    return result;
  }

  /// 媒体清单需要优先预取的资源：AES 密钥 / init map / 前 [maxSegments] 个分片。
  static List<Uri> resources(
    String playlist,
    Uri playlistUri, {
    int maxSegments = 3,
  }) {
    final result = <Uri>[];
    final seen = <String>{};
    for (final uri in [
      ...keysAndMap(playlist, playlistUri),
      ...segmentUris(playlist, playlistUri, maxSegments: maxSegments),
    ]) {
      if (seen.add(uri.toString())) result.add(uri);
    }
    return result;
  }
}

/// 一次 [HgHlsProxy.prefetch] 的结果。
///
/// 区分「完整成功」与「部分成功」：
/// - [complete] 仅在主清单成功、未中止且没有任何清单/密钥/分片加载失败时为 true；
/// - 部分失败时 [failedTargets] 列出失败资源；再次预取同一地址会复用已缓存
///   资源、只补抓缺失项；
/// - 因 `maxPrefetchResources`/`maxPrefetchBytes` 主动跳过的资源不算失败
///   （受控上限），不会导致无限重试。
class HlsPrefetchResult {
  const HlsPrefetchResult({
    required this.manifestOk,
    required this.attempted,
    required this.succeeded,
    required this.failedTargets,
    required this.aborted,
    required this.bytesFetched,
    this.cacheHits = 0,
  });

  final bool manifestOk;
  final int attempted;
  final int succeeded;
  final List<String> failedTargets;
  final bool aborted;

  /// 本次实际从网络读取的字节数（命中本地缓存的不计入）。
  final int bytesFetched;

  /// 本次预取命中的本地缓存资源数（不再回源）。
  final int cacheHits;

  int get failedCount => failedTargets.length;

  bool get complete => manifestOk && !aborted && failedTargets.isEmpty;

  @override
  String toString() =>
      'HlsPrefetchResult(manifestOk: $manifestOk, attempted: $attempted, '
      'succeeded: $succeeded, failed: ${failedTargets.length}, '
      'aborted: $aborted, bytesFetched: $bytesFetched, cacheHits: $cacheHits)';
}

class _VariantResources {
  const _VariantResources({
    required this.playlistUri,
    required this.keys,
    required this.segments,
  });

  final Uri playlistUri;
  final List<Uri> keys;
  final List<Uri> segments;
}

/// 本地 HLS 缓存代理。
///
/// 为什么需要它：media_kit/libmpv 直连远端 m3u8，自己不会使用 App 侧的 HTTP
/// 缓存。要让「预加载的视频媒体」真正被播放消费，必须让播放器请求本地回环代理：
/// - 清单与分片（含 AES-128 key / init map）落盘到有上限的 LRU 磁盘缓存；
/// - 清单里的 URI 全部重写为代理地址，libmpv 后续请求自然命中缓存；
/// - 索引持久化到 `index.json`，代理实例/进程重启后有效缓存仍可复用；
/// - 预取覆盖 master 的多个码率变体（默认最多 [maxVariants] 个，含最高/最低），
///   各变体前若干分片按轮询顺序抓取，受总资源数与总流量上限约束；
/// - 只监听 `127.0.0.1`，仅支持 http/https 远端地址，避免变成开放代理。
class HgHlsProxy {
  HgHlsProxy({
    Directory? cacheDir,
    this.maxCacheBytes = 48 * 1024 * 1024,
    this.maxFileBytes = 12 * 1024 * 1024,
    this.fetchTimeout = const Duration(seconds: 15),
    this.maxEntryAge = const Duration(hours: 6),
    this.maxManifestAge = const Duration(minutes: 3),
    this.maxPrefetchBytes = 12 * 1024 * 1024,
    this.maxPrefetchResources = 24,
    this.maxVariants = 4,
  }) : _cacheDir = cacheDir;

  final Directory? _cacheDir;
  final int maxCacheBytes;
  final int maxFileBytes;
  final Duration fetchTimeout;

  /// 缓存条目最长保留时间（覆盖预取后跨实例/重启的短时复用）。
  final Duration maxEntryAge;

  /// m3u8 清单缓存最长保留时间：清单内 AES key / 分片地址带短期签名，
  /// 复用过期清单会导致 key/分片 403，故按移动端播放地址 TTL 定期回源刷新。
  final Duration maxManifestAge;

  /// 单次预取允许从网络读取的最大字节数（各变体分片共享预算）。
  final int maxPrefetchBytes;

  /// 单次预取最多处理的密钥/map/分片数量（各变体共享）。
  final int maxPrefetchResources;

  /// 预取覆盖的最大变体数量（实际播放时未覆盖变体按需经代理缓存）。
  final int maxVariants;

  static const String _referer = 'https://huangguoai.com/';
  static const String _indexFileName = 'index.json';

  HttpServer? _server;
  HttpClient? _client;
  Directory? _dir;
  String? _baseUrl;
  Future<void>? _starting;
  bool _disposed = false;

  final Map<String, _CacheEntry> _index = {};
  final Map<String, Future<_LoadedResource>> _inflight = {};
  int _totalBytes = 0;
  Future<void> _indexWrite = Future<void>.value();

  bool get isRunning => _server != null && !_disposed;

  String? get baseUrl => _baseUrl;

  /// 启动本地代理（幂等；失败后允许重试）。
  Future<void> start() async {
    if (_disposed) throw StateError('HgHlsProxy disposed');
    final existing = _starting;
    if (existing != null) return existing;
    final future = _doStart();
    _starting = future;
    try {
      await future;
    } catch (_) {
      if (identical(_starting, future)) _starting = null;
      rethrow;
    }
  }

  Future<void> _doStart() async {
    final dir =
        _cacheDir ??
        Directory('${Directory.systemTemp.path}/hg_hls_proxy_$pid');
    await dir.create(recursive: true);
    _dir = dir;
    await _loadIndex();
    await _cleanOrphans(dir);
    final client = HttpClient()..connectionTimeout = fetchTimeout;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _client = client;
    _server = server;
    _baseUrl = 'http://127.0.0.1:${server.port}';
    server.listen((request) {
      unawaited(_handle(request));
    });
  }

  /// 读取持久化索引，校验文件/大小/有效期；损坏或缺失条目自动丢弃。
  Future<void> _loadIndex() async {
    final dir = _dir;
    if (dir == null) return;
    _index.clear();
    _totalBytes = 0;
    final indexFile = File('${dir.path}/$_indexFileName');
    if (!await indexFile.exists()) return;
    try {
      final decoded = jsonDecode(await indexFile.readAsString());
      if (decoded is! Map) throw const FormatException('bad index');
      final rawEntries = decoded['entries'];
      if (rawEntries is! Map) throw const FormatException('bad entries');
      final now = DateTime.now().millisecondsSinceEpoch;
      final maxFutureSkew = const Duration(days: 1).inMilliseconds;
      rawEntries.forEach((key, value) {
        if (key is! String || value is! Map) return;
        final file = value['file'];
        final contentType = value['contentType'];
        final size = value['size'];
        final savedAt = value['savedAt'];
        final lastUsed = value['lastUsed'];
        if (file is! String || contentType is! String) return;
        if (size is! int || size <= 0 || size > maxCacheBytes) return;
        if (file.isEmpty || file.contains('/') || file.contains('\\')) return;
        if (savedAt is! int) return;
        if (now - savedAt > maxEntryAge.inMilliseconds ||
            savedAt - now > maxFutureSkew) {
          return;
        }
        final path = '${dir.path}/$file';
        final f = File(path);
        try {
          if (!f.existsSync() || f.lengthSync() != size) return;
        } catch (_) {
          return;
        }
        _index[key] = _CacheEntry(
          fileName: file,
          path: path,
          contentType: contentType,
          size: size,
          lastUsed: lastUsed is int ? lastUsed : savedAt,
          savedAt: savedAt,
        );
        _totalBytes += size;
      });
      // 索引超出容量上限时按最近使用时间淘汰
      if (_evictIfNeeded()) {
        unawaited(_saveIndex());
      }
    } catch (_) {
      _index.clear();
      _totalBytes = 0;
    }
  }

  /// 删除索引未引用的残留分片（损坏索引/被淘汰条目/临时文件）。
  Future<void> _cleanOrphans(Directory dir) async {
    final referenced = _index.values.map((e) => e.fileName).toSet();
    try {
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.isEmpty
            ? ''
            : entity.uri.pathSegments.last;
        if (name.startsWith(_indexFileName)) continue;
        if (name.endsWith('.bin') && !referenced.contains(name)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// 把远端地址包装成本地代理地址；非法/非 http(s) 原样返回。
  ///
  /// 代理路径保留原资源文件名（含后缀）：libmpv/ffmpeg 的 HLS 解复用器按
  /// URL 路径后缀判断分片类型（`allowed_segment_extensions`），未知后缀会被
  /// 直接拒绝，因此不能统一用 `/hls?u=...`。
  String proxyUrlFor(String originUrl) {
    final origin = _parseHttpUrl(originUrl);
    final base = _baseUrl;
    if (origin == null || base == null) return originUrl;
    return '$base/hls/${_proxyName(origin)}?u=${Uri.encodeQueryComponent(origin.toString())}';
  }

  /// 读取原始主清单并解析真实存在的清晰度档位（复用代理缓存与防盗链请求头）。
  ///
  /// 单流清单返回空列表；网络或代理不可用时返回空列表，由调用方保持自动档位。
  Future<List<QualityVariant>> manifestVariants(String originUrl) async {
    final origin = _parseHttpUrl(originUrl);
    if (origin == null) return const <QualityVariant>[];
    try {
      await start();
      final res = await _load(origin);
      final text = _playlistText(res);
      if (text == null) return const <QualityVariant>[];
      return parseQualityVariants(text, origin);
    } catch (_) {
      return const <QualityVariant>[];
    }
  }

  static String _proxyName(Uri origin) {
    if (origin.pathSegments.isEmpty) return 'resource';
    final raw = origin.pathSegments.last;
    if (raw.isEmpty) return 'resource';
    final safe = raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return safe.isEmpty ? 'resource' : safe;
  }

  static Uri? _parseHttpUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty) return null;
    return uri;
  }

  /// 预取一个播放地址对应的 HLS 媒体。
  ///
  /// 行为：
  /// - 加载主清单；若为 master 则选择最多 [maxVariants] 个变体（含最高与最低
  ///   码率），预取这些变体的媒体清单；
  /// - 优先缓存各变体的 AES 密钥/init map，再按分片序号轮询各变体抓取
  ///   [maxSegments] 个分片，保证流量/资源上限受限时低码率变体也有分片可用；
  /// - 单次最多处理 [maxPrefetchResources] 个资源、从网络读取
  ///   [maxPrefetchBytes] 字节；已缓存资源直接复用，不重复下载；
  /// - 清单或资源失败不会抛出，而是记录在 [HlsPrefetchResult.failedTargets]，
  ///   之后再次调用会只补抓失败/缺失项；[shouldContinue] 返回 false 时尽快中止。
  Future<HlsPrefetchResult> prefetch(
    String originUrl, {
    int maxSegments = 2,
    int? maxVariants,
    int? maxPrefetchResources,
    int? maxPrefetchBytes,
    bool Function()? shouldContinue,
  }) async {
    var attempted = 0;
    var succeeded = 0;
    var cacheHits = 0;
    var bytesFetched = 0;
    var aborted = false;
    var manifestOk = false;
    final failed = <String>[];

    bool alive() => !_disposed && (shouldContinue == null || shouldContinue());

    HlsPrefetchResult build() => HlsPrefetchResult(
      manifestOk: manifestOk,
      attempted: attempted,
      succeeded: succeeded,
      failedTargets: List<String>.unmodifiable(failed),
      aborted: aborted,
      bytesFetched: bytesFetched,
      cacheHits: cacheHits,
    );

    Future<_LoadedResource?> load(Uri uri) async {
      if (!alive()) {
        aborted = true;
        return null;
      }
      attempted++;
      try {
        final res = await _load(uri);
        succeeded++;
        if (res.fromCache) {
          cacheHits++;
        } else {
          bytesFetched += res.bytes.length;
        }
        return res;
      } catch (_) {
        failed.add(uri.toString());
        return null;
      }
    }

    try {
      if (_disposed) {
        aborted = true;
        return build();
      }
      await start();
      if (!alive()) {
        aborted = true;
        return build();
      }
      final origin = _parseHttpUrl(originUrl);
      if (origin == null) return build();

      final first = await load(origin);
      if (first == null) return build();
      final firstText = _playlistText(first);
      if (firstText == null) {
        // 非 HLS（渐进式文件）：首个响应已尝试缓存即可
        manifestOk = true;
        return build();
      }
      manifestOk = true;

      final variantLimit = maxVariants ?? this.maxVariants;
      final List<Uri> playlistUris;
      if (HlsPlaylist.isMaster(firstText)) {
        final variants = HlsPlaylist.variants(firstText, origin);
        playlistUris = HlsPlaylist.selectVariants(variants, variantLimit);
        if (playlistUris.isEmpty) return build();
      } else {
        playlistUris = [origin];
      }

      // 各变体媒体清单并发拉取（保持选中顺序），减少多码率预取的首轮等待
      final playlistTexts = await Future.wait([
        for (final uri in playlistUris)
          () async {
            if (uri.toString() == origin.toString()) return firstText;
            if (!alive()) {
              aborted = true;
              return null;
            }
            final res = await load(uri);
            if (res == null) return null;
            final text = _playlistText(res);
            if (text == null) {
              failed.add(uri.toString());
              return null;
            }
            return text;
          }(),
      ]);
      final groups = <_VariantResources>[];
      for (var i = 0; i < playlistUris.length; i++) {
        final text = playlistTexts[i];
        if (text == null) continue;
        final uri = playlistUris[i];
        groups.add(
          _VariantResources(
            playlistUri: uri,
            keys: HlsPlaylist.keysAndMap(text, uri),
            segments: HlsPlaylist.segmentUris(
              text,
              uri,
              maxSegments: maxSegments,
            ),
          ),
        );
      }

      final resourceCap = maxPrefetchResources ?? this.maxPrefetchResources;
      final byteCap = maxPrefetchBytes ?? this.maxPrefetchBytes;

      // 生成待抓取资源序列（去重、受资源上限约束）：
      // 密钥 / init map 优先，再按分片序号轮询各变体，预算有限时每个变体
      // 也能先拿到靠前的分片。
      final planned = <Uri>[];
      final seenResources = <String>{};
      void plan(Uri uri) {
        if (planned.length >= resourceCap) return;
        if (seenResources.add(uri.toString())) planned.add(uri);
      }

      for (final group in groups) {
        for (final uri in group.keys) {
          plan(uri);
        }
      }
      for (var i = 0; i < maxSegments; i++) {
        for (final group in groups) {
          if (i >= group.segments.length) continue;
          plan(group.segments[i]);
        }
      }

      // 小并发（4）预先缓存：原本逐资源串行需要多次 RTT，并发后一轮即可
      // 把清单/密钥/靠前分片写入磁盘；已中止或超出字节预算时停止启动新任务。
      // 同一资源的并发请求由 [_inflight] / 磁盘缓存合并去重。
      const maxConcurrency = 4;
      var nextResource = 0;
      Future<void> worker() async {
        while (true) {
          if (aborted) return;
          if (!alive()) {
            aborted = true;
            return;
          }
          if (nextResource >= planned.length) return;
          if (bytesFetched >= byteCap) return;
          final uri = planned[nextResource++];
          await load(uri);
        }
      }

      await Future.wait([for (var i = 0; i < maxConcurrency; i++) worker()]);
      return build();
    } catch (_) {
      return build();
    }
  }

  String? _playlistText(_LoadedResource res) {
    try {
      final text = utf8.decode(res.bytes, allowMalformed: true);
      return HlsPlaylist.looksLike(text) ? text : null;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // HTTP 代理处理
  // ---------------------------------------------------------------------------

  Future<void> _handle(HttpRequest request) async {
    try {
      if (request.method != 'GET' && request.method != 'HEAD') {
        request.response.statusCode = HttpStatus.methodNotAllowed;
        await request.response.close();
        return;
      }
      final raw = request.uri.queryParameters['u'];
      final origin = raw == null ? null : _parseHttpUrl(raw);
      if (origin == null) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
        return;
      }
      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      final range = _RangeRequest.parse(rangeHeader);
      _LoadedResource resource;
      try {
        resource = await _load(origin);
      } on _TooLargeException {
        // 超出缓存上限的大文件：带 Range 直接透传上游，避免整文件读入内存
        await _passthrough(request, origin, range: rangeHeader);
        return;
      }
      // 磁盘缓存保留原始清单；下发给播放器时按当前代理端口重写 URI，
      // 保证 libmpv 后续的清单/分片/key 请求都回到本代理并命中缓存。
      //
      // 注意：libmpv/ffmpeg 对所有 HTTP 请求默认附带 `Range: bytes=0-`，
      // 因此不能一见 Range 就透传上游——那会下发未重写的清单，使播放器
      // 绕过代理直连 CDN（缺少 Referer 而被拒）。清单始终忽略 Range
      // 返回完整的重写内容；二进制资源再按 Range 切片。
      final playlist = _playlistText(resource);
      if (playlist != null) {
        final rewritten = HlsPlaylist.rewrite(
          playlist,
          origin,
          (abs) => proxyUrlFor(abs),
        );
        final bytes = Uint8List.fromList(utf8.encode(rewritten));
        request.response.statusCode = HttpStatus.ok;
        request.response.headers
          ..set(HttpHeaders.contentTypeHeader, 'application/vnd.apple.mpegurl')
          ..set(HttpHeaders.cacheControlHeader, 'no-store')
          ..set(HttpHeaders.acceptRangesHeader, 'none');
        request.response.headers.contentLength = bytes.length;
        if (request.method != 'HEAD') request.response.add(bytes);
        await request.response.close();
        return;
      }

      final bytes = resource.bytes;
      final total = bytes.length;
      request.response.headers
        ..set(HttpHeaders.contentTypeHeader, resource.contentType)
        ..set(HttpHeaders.cacheControlHeader, 'no-store')
        ..set(HttpHeaders.acceptRangesHeader, 'bytes');

      final slice = range == null ? null : range.resolve(total);
      if (range != null && slice == null) {
        // 无法满足的 Range：按 RFC 7233 返回 416
        request.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        request.response.headers
          ..set(HttpHeaders.contentRangeHeader, 'bytes */$total')
          ..contentLength = 0;
        await request.response.close();
        return;
      }
      if (slice != null) {
        final length = slice.end - slice.start + 1;
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers
          ..set(
            HttpHeaders.contentRangeHeader,
            'bytes ${slice.start}-${slice.end}/$total',
          )
          ..contentLength = length;
        if (request.method != 'HEAD') {
          request.response.add(
            Uint8List.sublistView(bytes, slice.start, slice.end + 1),
          );
        }
      } else {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentLength = total;
        if (request.method != 'HEAD') request.response.add(bytes);
      }
      await request.response.close();
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.badGateway;
        await request.response.close();
      } catch (_) {}
    }
  }

  /// 大文件 / Range 请求：直接透传，不进缓存。
  Future<void> _passthrough(
    HttpRequest request,
    Uri origin, {
    String? range,
  }) async {
    final client = _client ?? (HttpClient()..connectionTimeout = fetchTimeout);
    HttpClientResponse? upstream;
    try {
      final req = await client.getUrl(origin);
      req.followRedirects = true;
      req.headers.set(HttpHeaders.refererHeader, _referer);
      req.headers.set(HttpHeaders.userAgentHeader, 'HuangguoFlutter/1.0');
      if (range != null) req.headers.set(HttpHeaders.rangeHeader, range);
      upstream = await req.close().timeout(fetchTimeout);
      request.response.statusCode = upstream.statusCode;
      for (final name in const [
        HttpHeaders.contentTypeHeader,
        HttpHeaders.contentLengthHeader,
        HttpHeaders.acceptRangesHeader,
        HttpHeaders.contentRangeHeader,
      ]) {
        final value = upstream.headers.value(name);
        if (value != null) request.response.headers.set(name, value);
      }
      await upstream.pipe(request.response);
    } catch (_) {
      try {
        if (request.response.contentLength < 0) {
          request.response.statusCode = HttpStatus.badGateway;
        }
        await request.response.close();
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // 下载 / 磁盘缓存
  // ---------------------------------------------------------------------------

  Future<_LoadedResource> _load(Uri origin) {
    final key = origin.toString();
    final cached = _index[key];
    if (cached != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final isManifest = cached.contentType.contains('mpegurl') ||
          origin.path.toLowerCase().endsWith('.m3u8');
      final expired = isManifest && now - cached.savedAt > maxManifestAge.inMilliseconds;
      if (!expired) {
        final file = File(cached.path);
        try {
          if (file.existsSync()) {
            cached.lastUsed = now;
            return file.readAsBytes().then(
              (bytes) => _LoadedResource(
                bytes: bytes,
                contentType: cached.contentType,
                fromCache: true,
              ),
            );
          }
        } catch (_) {}
      }
      _removeEntry(key);
      unawaited(_saveIndex());
    }
    final pending = _inflight[key];
    if (pending != null) return pending;
    late final Future<_LoadedResource> future;
    future = _fetchAndStore(origin).whenComplete(() {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    });
    _inflight[key] = future;
    return future;
  }

  Future<_LoadedResource> _fetchAndStore(Uri origin) async {
    final client = _client;
    if (client == null) throw StateError('proxy not started');
    final req = await client.getUrl(origin);
    req.followRedirects = true;
    req.headers.set(HttpHeaders.refererHeader, _referer);
    req.headers.set(HttpHeaders.userAgentHeader, 'HuangguoFlutter/1.0');
    req.headers.set(
      HttpHeaders.acceptHeader,
      'application/vnd.apple.mpegurl, application/x-mpegURL, video/*, */*',
    );
    final resp = await req.close().timeout(fetchTimeout);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      try {
        await resp.drain<void>();
      } catch (_) {}
      throw HttpException('HTTP ${resp.statusCode}', uri: origin);
    }
    final contentType =
        resp.headers.contentType?.mimeType ?? 'application/octet-stream';
    final declared = resp.contentLength;
    if (declared > maxFileBytes) {
      try {
        await resp.drain<void>();
      } catch (_) {}
      throw const _TooLargeException();
    }

    final builder = BytesBuilder(copy: false);
    var total = 0;
    await for (final chunk in resp.timeout(fetchTimeout)) {
      total += chunk.length;
      if (total > maxFileBytes) {
        throw const _TooLargeException();
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    await _store(origin.toString(), bytes, contentType);
    return _LoadedResource(
      bytes: bytes,
      contentType: contentType,
      fromCache: false,
    );
  }

  Future<void> _store(String key, Uint8List bytes, String contentType) async {
    final dir = _dir;
    if (dir == null || _disposed) return;
    // 超过缓存上限的单体不进缓存（仍返回给当前请求）
    if (bytes.length > maxCacheBytes) return;
    final fileName = '${_hashKey(key)}.bin';
    final path = '${dir.path}/$fileName';
    try {
      await File(path).writeAsBytes(bytes, flush: false);
    } catch (_) {
      return;
    }
    _removeEntry(key, deleteFile: false);
    final now = DateTime.now().millisecondsSinceEpoch;
    _index[key] = _CacheEntry(
      fileName: fileName,
      path: path,
      contentType: contentType,
      size: bytes.length,
      lastUsed: now,
      savedAt: now,
    );
    _totalBytes += bytes.length;
    _evictIfNeeded();
    await _saveIndex();
  }

  bool _evictIfNeeded() {
    var changed = false;
    while (_totalBytes > maxCacheBytes && _index.length > 1) {
      String? oldestKey;
      var oldest = 1 << 62;
      for (final entry in _index.entries) {
        if (entry.value.lastUsed < oldest) {
          oldest = entry.value.lastUsed;
          oldestKey = entry.key;
        }
      }
      if (oldestKey == null) break;
      _removeEntry(oldestKey);
      changed = true;
    }
    return changed;
  }

  void _removeEntry(String key, {bool deleteFile = true}) {
    final entry = _index.remove(key);
    if (entry == null) return;
    _totalBytes -= entry.size;
    if (_totalBytes < 0) _totalBytes = 0;
    if (!deleteFile) return;
    try {
      final file = File(entry.path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {}
  }

  /// 当前已缓存的资源个数（测试与诊断用）。
  int get cachedResourceCount => _index.length;

  /// 当前已缓存资源地址（测试与诊断用）。
  List<String> get cachedKeys => List<String>.unmodifiable(_index.keys);

  // ---------------------------------------------------------------------------
  // 索引持久化（atomic rename + 串行写）
  // ---------------------------------------------------------------------------

  Future<void> _saveIndex() {
    final next = _indexWrite.then((_) => _writeIndexFile());
    _indexWrite = next.catchError((_) {});
    return _indexWrite;
  }

  Future<void> _writeIndexFile() async {
    final dir = _dir;
    if (dir == null) return;
    final entries = <String, dynamic>{};
    for (final entry in _index.entries) {
      final value = entry.value;
      entries[entry.key] = <String, dynamic>{
        'file': value.fileName,
        'contentType': value.contentType,
        'size': value.size,
        'lastUsed': value.lastUsed,
        'savedAt': value.savedAt,
      };
    }
    final tmp = File('${dir.path}/$_indexFileName.tmp');
    final target = File('${dir.path}/$_indexFileName');
    try {
      await tmp.writeAsString(
        jsonEncode(<String, dynamic>{'version': 1, 'entries': entries}),
        flush: false,
      );
      await tmp.rename(target.path);
    } catch (_) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
  }

  static String _hashKey(String input) {
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final c in input.codeUnits) {
      h1 = ((h1 ^ c) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 + c) * 0x85ebca6b) & 0xFFFFFFFF;
      h2 = (h2 ^ (h2 >> 13)) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> dispose() async {
    if (_disposed && _server == null) return;
    _disposed = true;
    final server = _server;
    _server = null;
    _baseUrl = null;
    if (server != null) {
      try {
        await server.close(force: true);
      } catch (_) {}
    }
    _client?.close(force: true);
    _client = null;
    _inflight.clear();
    // 退出前把最新 lastUsed/savedAt 等落盘，供下一个实例/进程复用
    await _saveIndex();
    _index.clear();
    _totalBytes = 0;
    _dir = null;
    _starting = null;
  }
}

class _CacheEntry {
  _CacheEntry({
    required this.fileName,
    required this.path,
    required this.contentType,
    required this.size,
    required this.lastUsed,
    required this.savedAt,
  });

  final String fileName;
  final String path;
  final String contentType;
  final int size;

  /// 最近访问时间（epoch ms），跨实例排序/淘汰使用。
  int lastUsed;

  /// 写入缓存时间（epoch ms），用于过期清理。
  final int savedAt;
}

class _LoadedResource {
  const _LoadedResource({
    required this.bytes,
    required this.contentType,
    required this.fromCache,
  });

  final Uint8List bytes;
  final String contentType;
  final bool fromCache;
}

class _TooLargeException implements Exception {
  const _TooLargeException();
}

/// 单段 HTTP `Range` 头解析（仅支持 `bytes=` 单区间）。
///
/// 多段、非 bytes 或非法格式解析为 null，调用方按无 Range 处理（返回完整 200）；
/// 解析成功但超出资源长度时 [resolve] 返回 null，由调用方回 416。
class _RangeRequest {
  const _RangeRequest({this.start, this.end, this.suffix});

  /// 起始字节（后缀范围如 `bytes=-500` 时为 null）。
  final int? start;

  /// 结束字节（闭区间；`bytes=500-` 时为 null）。
  final int? end;

  /// 后缀长度（`bytes=-500` 表示最后 500 字节）。
  final int? suffix;

  static _RangeRequest? parse(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.length < 6 || value.substring(0, 6).toLowerCase() != 'bytes=') {
      return null;
    }
    final spec = value.substring(6).trim();
    if (spec.isEmpty || spec.contains(',')) return null;
    final dash = spec.indexOf('-');
    if (dash < 0) return null;
    final left = spec.substring(0, dash).trim();
    final right = spec.substring(dash + 1).trim();
    if (left.isEmpty) {
      final suffix = int.tryParse(right);
      if (suffix == null || suffix <= 0) return null;
      return _RangeRequest(suffix: suffix);
    }
    final start = int.tryParse(left);
    if (start == null || start < 0) return null;
    if (right.isEmpty) return _RangeRequest(start: start);
    final end = int.tryParse(right);
    if (end == null || end < start) return null;
    return _RangeRequest(start: start, end: end);
  }

  /// 解析为 `[start, end]` 闭区间；资源为空或起点越界时返回 null。
  ({int start, int end})? resolve(int total) {
    if (total <= 0) return null;
    final suffixLen = suffix;
    if (suffixLen != null) {
      final s = total - suffixLen;
      return (start: s < 0 ? 0 : s, end: total - 1);
    }
    final s = start!;
    if (s >= total) return null;
    final e = end == null || end! >= total ? total - 1 : end!;
    return (start: s, end: e);
  }
}

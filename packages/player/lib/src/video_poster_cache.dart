import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'video_poster_source.dart';

/// 从视频源或关键帧提取 poster 字节；失败时应返回 null（不得抛异常）。
typedef VideoPosterFetch = Future<Uint8List?> Function(
  String videoUrl, {
  required Duration timeout,
});

/// 从视频源元数据解析自带 poster URL；不可用时返回 null。
typedef VideoPosterUrlResolver = Future<String?> Function(
  String videoUrl, {
  required Duration timeout,
});

/// 视频自身 poster / 关键帧的两级缓存（内存 LRU + 磁盘 LRU）。
///
/// 设计要点：
/// - key 由「视频地址（含集数/作品 ID）」确定性哈希得到，与剧集封面图无关；
/// - 内存命中同步返回（[peek]），不产生任何加载帧；
/// - 磁盘命中校验文件有效期与图片魔数后回填内存；
/// - 并发相同 key 的请求合并（in-flight dedupe），避免重复解码；
/// - 失败/超时统一返回 null，调用方退回纯黑，不缓存失败结果；
/// - 内存条数、磁盘总字节数、磁盘条数与过期时间均有上限，并按 LRU 淘汰。
class VideoPosterCache {
  VideoPosterCache({
    Directory? directory,
    this.maxMemoryEntries = 24,
    this.maxDiskBytes = 64 * 1024 * 1024,
    this.maxDiskEntries = 120,
    this.maxAge = const Duration(days: 7),
    this.fetchTimeout = const Duration(seconds: 6),
    this.maxConcurrentFetches = 1,
    VideoPosterFetch? fetcher,
    VideoPosterUrlResolver? posterUrlResolver,
    DateTime Function()? now,
  })  : _directory = directory,
        _fetcher = fetcher ?? VideoPosterFetcher.fetch,
        _posterUrlResolver =
            posterUrlResolver ?? VideoPosterSource.resolvePosterUrl,
        _now = now ?? DateTime.now;

  /// 进程级默认实例。App 启动时可通过 [configure] 指定持久目录。
  static final VideoPosterCache instance = VideoPosterCache();

  /// 配置全局实例的磁盘目录（通常在 `getApplicationDocumentsDirectory()` 下）。
  static void configure({
    Directory? directory,
    int? maxMemoryEntries,
    int? maxDiskBytes,
    int? maxDiskEntries,
    Duration? maxAge,
    Duration? fetchTimeout,
  }) {
    if (directory != null) {
      instance._directory = directory;
      instance._diskIndexLoaded = false;
      instance._diskIndex.clear();
    }
    if (maxMemoryEntries != null) {
      instance.maxMemoryEntries = maxMemoryEntries;
    }
    if (maxDiskBytes != null) instance.maxDiskBytes = maxDiskBytes;
    if (maxDiskEntries != null) instance.maxDiskEntries = maxDiskEntries;
    if (maxAge != null) instance.maxAge = maxAge;
    if (fetchTimeout != null) instance.fetchTimeout = fetchTimeout;
  }

  Directory? _directory;
  final VideoPosterFetch _fetcher;
  final VideoPosterUrlResolver _posterUrlResolver;
  final DateTime Function() _now;

  int maxMemoryEntries;
  int maxDiskBytes;
  int maxDiskEntries;
  Duration maxAge;
  Duration fetchTimeout;
  int maxConcurrentFetches;

  /// 限制同时解码的 poster 数量：避免快速滑集时拉起过多 libmpv 实例。
  int _activeDecodes = 0;
  final List<Completer<void>> _slotWaiters = <Completer<void>>[];

  Future<T> _withFetchSlot<T>(Future<T> Function() action) async {
    final limit = maxConcurrentFetches < 1 ? 1 : maxConcurrentFetches;
    if (_activeDecodes >= limit) {
      final waiter = Completer<void>();
      _slotWaiters.add(waiter);
      await waiter.future;
    }
    _activeDecodes++;
    try {
      return await action();
    } finally {
      _activeDecodes--;
      if (_slotWaiters.isNotEmpty) {
        _slotWaiters.removeAt(0).complete();
      }
    }
  }

  /// key -> poster 字节；LinkedHashMap 的插入顺序即 LRU 顺序（末尾最新）。
  final LinkedHashMap<String, Uint8List> _memory =
      LinkedHashMap<String, Uint8List>();

  final Map<String, _DiskEntry> _diskIndex = <String, _DiskEntry>{};
  bool _diskIndexLoaded = false;
  final Map<String, Future<Uint8List?>> _inFlight =
      <String, Future<Uint8List?>>{};

  /// 计算缓存 key。包含作品 ID / 集数 / 视频地址（稳定且不含非法路径字符）。
  ///
  /// 建议传入接口返回的原始播放地址（而非本地代理地址），以保证直连与本地
  /// 代理模式下命中同一个缓存条目；无法提供原始地址时，本地回环代理地址会
  /// 归一化为 path+query 参与哈希。
  static String keyFor(
    String videoUrl, {
    String? mediaId,
    int? episode,
  }) {
    final parts = <String>[
      if (mediaId != null && mediaId.trim().isNotEmpty) 'm=${mediaId.trim()}',
      if (episode != null) 'e=$episode',
      'u=${normalizeUrl(videoUrl)}',
    ];
    return _fnv1a128(parts.join('|'));
  }

  /// 规范化视频地址：去 fragment、统一 scheme/host 大小写、回环代理去端口。
  static String normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.isEmpty) return trimmed;
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final loopback = host == '127.0.0.1' ||
        host == '::1' ||
        host == 'localhost' ||
        host.endsWith('.localhost');
    if (loopback) {
      return 'local:${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
    }
    final normalized = uri.removeFragment().replace(
          scheme: scheme,
          host: host,
        );
    return normalized.toString();
  }

  /// 校验图片字节是否为常见 poster 格式（JPEG / PNG / WebP）。
  static bool isValidImage(Uint8List? bytes) {
    if (bytes == null || bytes.length < 32) return false;
    // JPEG: FF D8 FF
    if (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) return true;
    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return true;
    }
    // WebP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// 同步读取内存缓存；命中时立即可用，不触发任何解码/IO。
  Uint8List? peek(
    String videoUrl, {
    String? mediaId,
    int? episode,
  }) {
    return peekByKey(keyFor(videoUrl, mediaId: mediaId, episode: episode));
  }

  /// 按 key 同步读取内存缓存并刷新 LRU 顺序。
  Uint8List? peekByKey(String key) {
    final bytes = _memory.remove(key);
    if (bytes == null) return null;
    _memory[key] = bytes;
    _touchDisk(key);
    return bytes;
  }

  /// 仅检查磁盘缓存（不触发解码），命中时回填内存并返回字节。
  Future<Uint8List?> peekDiskByKey(String key) async {
    final bytes = await _readDisk(key);
    if (bytes != null) _putMemory(key, bytes);
    return bytes;
  }

  /// 获取 poster：内存 → 磁盘 →（自带 poster URL → 关键帧），失败返回 null。
  ///
  /// [posterUrl] 可用于传入接口字段直接给出的视频自带 poster 地址。
  Future<Uint8List?> get(
    String videoUrl, {
    String? mediaId,
    int? episode,
    String? posterUrl,
    Duration? timeout,
  }) {
    return getByKey(
      keyFor(videoUrl, mediaId: mediaId, episode: episode),
      videoUrl: videoUrl,
      posterUrl: posterUrl,
      timeout: timeout,
    );
  }

  /// 以显式 key 获取 poster（便于测试与复用）。
  Future<Uint8List?> getByKey(
    String key, {
    required String videoUrl,
    String? posterUrl,
    Duration? timeout,
  }) async {
    final mem = peekByKey(key);
    if (mem != null) return mem;

    final disk = await _readDisk(key);
    if (disk != null) {
      _putMemory(key, disk);
      return disk;
    }

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final effectiveTimeout = timeout ?? fetchTimeout;
    final future = _withFetchSlot(
      () => _resolve(
        key: key,
        videoUrl: videoUrl,
        posterUrl: posterUrl,
        timeout: effectiveTimeout,
      ),
    ).timeout(effectiveTimeout).catchError((Object _) => null);
    _inFlight[key] = future;
    return future.whenComplete(() => _inFlight.remove(key));
  }

  /// 将外部已取得的视频关键帧字节写入两级缓存（如主播放器真实首帧截图）。
  ///
  /// 非法图片字节一律忽略；供页面在首帧确认后回填 poster，
  /// 使回滑/同剧切集直接命中内存或磁盘缓存。
  Future<void> putBytes(String key, Uint8List? bytes) async {
    if (bytes == null || !isValidImage(bytes)) return;
    _putMemory(key, bytes);
    await _writeDisk(key, bytes);
  }

  Future<Uint8List?> _resolve({
    required String key,
    required String videoUrl,
    String? posterUrl,
    required Duration timeout,
  }) async {
    try {
      Uint8List? bytes;
      final effectivePosterUrl = posterUrl?.trim();
      if (effectivePosterUrl != null && effectivePosterUrl.isNotEmpty) {
        bytes = await VideoPosterSource.fetchImage(
          effectivePosterUrl,
          timeout: timeout,
        );
      }
      if (!isValidImage(bytes) && videoUrl.trim().isNotEmpty) {
        final resolved = await _posterUrlResolver(videoUrl, timeout: timeout);
        if (resolved != null && resolved.trim().isNotEmpty) {
          bytes = await VideoPosterSource.fetchImage(
            resolved,
            timeout: timeout,
          );
        }
      }
      if (!isValidImage(bytes) && videoUrl.trim().isNotEmpty) {
        bytes = await _fetcher(videoUrl, timeout: timeout);
      }
      if (bytes == null || !isValidImage(bytes)) return null;
      _putMemory(key, bytes);
      await _writeDisk(key, bytes);
      return bytes;
    } catch (_) {
      // 任何解析/解码/磁盘异常都退化为 null，由调用方显示纯黑。
      return null;
    }
  }

  void _putMemory(String key, Uint8List bytes) {
    _memory.remove(key);
    _memory[key] = bytes;
    while (_memory.length > maxMemoryEntries && _memory.isNotEmpty) {
      _memory.remove(_memory.keys.first);
    }
  }

  Directory get _cacheDir => Directory(
        '${(_directory ?? Directory.systemTemp).path}'
        '${Platform.pathSeparator}hg_video_posters',
      );

  String _filePath(String key) =>
      '${_cacheDir.path}${Platform.pathSeparator}$key.jpg';

  Future<void> _loadDiskIndex() async {
    if (_diskIndexLoaded) return;
    _diskIndexLoaded = true;
    final dir = _cacheDir;
    if (!dir.existsSync()) return;
    try {
      final entities = dir.listSync().whereType<File>().toList();
      for (final file in entities) {
        final name = file.uri.pathSegments.last;
        if (!name.endsWith('.jpg') || name.endsWith('.tmp')) continue;
        final key = name.substring(0, name.length - 4);
        if (key.isEmpty || key.length > 64) continue;
        try {
          final stat = file.statSync();
          if (stat.size <= 0 || stat.size > maxDiskBytes) continue;
          _diskIndex[key] = _DiskEntry(key, file, stat.size, stat.modified);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<Uint8List?> _readDisk(String key) async {
    try {
      await _loadDiskIndex();
      final entry = _diskIndex[key];
      if (entry == null) return null;
      if (_now().difference(entry.modified) > maxAge) {
        await _deleteDiskEntry(entry);
        return null;
      }
      final bytes = await entry.file.readAsBytes();
      if (!isValidImage(bytes)) {
        await _deleteDiskEntry(entry);
        return null;
      }
      _touchDisk(key);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  void _touchDisk(String key) {
    final entry = _diskIndex[key];
    if (entry == null) return;
    final now = _now();
    entry.modified = now;
    try {
      entry.file.setLastModifiedSync(now);
    } catch (_) {}
  }

  Future<void> _writeDisk(String key, Uint8List bytes) async {
    try {
      await _loadDiskIndex();
      final dir = _cacheDir;
      if (!dir.existsSync()) await dir.create(recursive: true);
      final target = File(_filePath(key));
      final temp = File('${_filePath(key)}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
      final now = _now();
      try {
        target.setLastModifiedSync(now);
      } catch (_) {}
      _diskIndex[key] = _DiskEntry(key, target, bytes.length, now);
      await _pruneDisk();
    } catch (_) {}
  }

  Future<void> _pruneDisk() async {
    await _loadDiskIndex();
    final now = _now();
    for (final entry in _diskIndex.values.toList()) {
      if (now.difference(entry.modified) > maxAge) {
        await _deleteDiskEntry(entry);
      }
    }
    final entries = _diskIndex.values.toList()
      ..sort((a, b) => a.modified.compareTo(b.modified));
    var totalBytes = entries.fold<int>(0, (sum, e) => sum + e.size);
    var count = entries.length;
    for (final entry in entries) {
      if (totalBytes <= maxDiskBytes && count <= maxDiskEntries) break;
      await _deleteDiskEntry(entry);
      totalBytes -= entry.size;
      count--;
    }
  }

  Future<void> _deleteDiskEntry(_DiskEntry entry) async {
    _diskIndex.remove(entry.key);
    try {
      if (entry.file.existsSync()) await entry.file.delete();
    } catch (_) {}
  }

  /// 清空内存与磁盘缓存（如设置页「清除缓存」）。
  Future<void> clear() async {
    _memory.clear();
    _diskIndex.clear();
    _diskIndexLoaded = false;
    try {
      final dir = _cacheDir;
      if (dir.existsSync()) {
        for (final entity in dir.listSync()) {
          try {
            entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// 释放内存引用（不删除磁盘文件）。
  void dispose() {
    _memory.clear();
    _diskIndex.clear();
  }

  /// 128 位 FNV-1a：跨平台/跨进程稳定的短哈希，用作缓存文件名。
  static String _fnv1a128(String input) {
    // 使用 63 位掩码避开 Dart VM 64 位有符号整数溢出时的负号。
    const mask = 0x7fffffffffffffff;
    const prime = 0x100000001b3;
    var h1 = 0x4bf29ce484222325;
    var h2 = 0x04222325cbf29ce4;
    for (final byte in utf8.encode(input)) {
      h1 = ((h1 ^ byte) * prime) & mask;
      h2 = (((h2 ^ byte) * prime) & mask) ^ 0x3e3779b97f4a7c15;
      h2 &= mask;
    }
    return '${h1.toRadixString(16).padLeft(16, '0')}'
        '${h2.toRadixString(16).padLeft(16, '0')}';
  }
}

class _DiskEntry {
  _DiskEntry(this.key, this.file, this.size, this.modified);

  final String key;
  final File file;
  final int size;
  DateTime modified;
}

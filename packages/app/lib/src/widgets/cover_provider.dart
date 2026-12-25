import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:path_provider/path_provider.dart';

/// 加密封面下载与解密缓存（供 [CachedNetworkImage] 的自定义 CacheManager 使用）：
/// 下载 → AES-128-CBC 解密（`core/CoverImageCrypto`）→ 完整性与解码校验 →
/// 原子落盘 → 返回解码后的 PNG/JPEG 文件。
///
/// 关键健壮性约束：
/// - 同一 URL 的并发请求合并到 [_inflight]，失败时立即解除去重，不残留失败 Future；
/// - 只有「文件头 + 结束标记完整 + 引擎可解码」的图片才会进入磁盘缓存，避免
///   首次失败写出带正确文件头的半截图，后续网络恢复仍一直命中坏缓存；
/// - [invalidate] 在加载/解码失败时删除坏缓存与 Flutter 内存缓存，下一次重试必走网络；
/// - 磁盘缓存上限 300 张，超出时按最后修改时间淘汰最旧文件；文件名取 SHA-256，
///   避免旧实现 `hashCode + length` 的 32 位碰撞。
class HgCoverStore {
  HgCoverStore._();

  static const int maxCachedFiles = 300;
  static const int _headerBytes = 16;
  static final Map<String, Future<File>> _inflight = {};
  static final Map<String, File> _memory = {};
  static final Set<String> _writingTemps = {};
  static const LocalFileSystem _fs = LocalFileSystem();

  /// 仅测试使用：覆盖缓存目录，避免依赖 path_provider 平台通道。
  @visibleForTesting
  static Future<io.Directory> Function()? cacheDirProvider;

  /// 仅测试使用：关闭引擎解码探针（便于用合成字节流验证缓存流程）。
  @visibleForTesting
  static bool verifyDecode = true;

  /// URL 对应的稳定磁盘文件名（SHA-256，无 32 位哈希碰撞风险）。
  static String fileNameOf(String url) =>
      sha256.convert(utf8.encode(url)).toString();

  static io.File _fileOf(io.Directory dir, String url) =>
      io.File('${dir.path}/${fileNameOf(url)}.img');

  /// 同步读取内存中的命中文件（供 `CacheManager.getFileFromCache` 使用）。
  static File? peekCachedFile(String url) => _memory[url];

  /// 获取解密后的本地封面文件（缓存命中则直接返回，不再走网络）。
  ///
  /// 失败既不写缓存也不污染 [_inflight]，网络恢复后的下一次调用必然重试。
  static Future<File> cachedFile(String url) async {
    if (url.isEmpty) {
      throw ArgumentError.value(url, 'url', 'empty cover url');
    }

    // 命中内存缓存时移到 LRU 末尾，并确认缓存文件仍然完整有效
    final memoryFile = _memory.remove(url);
    if (memoryFile != null && await _isValidCachedFile(memoryFile)) {
      _remember(url, memoryFile);
      return memoryFile;
    }

    final existing = _inflight[url];
    if (existing != null) return existing;

    final future = _fetchAndDecrypt(url);
    _inflight[url] = future;
    // 清理逻辑挂在 future 自身：无论哪个调用者先恢复，成功/失败都会
    // 立刻解除去重，避免一次网络失败把后续请求永久绑定到失败的 Future。
    // 必须消费 whenComplete 派生 Future 的错误，否则会泄漏 unhandled error。
    unawaited(
      future.whenComplete(() {
        if (identical(_inflight[url], future)) _inflight.remove(url);
      }).then<void>((_) {}, onError: (Object _) {}),
    );
    try {
      final file = await future;
      _remember(url, file);
      return file;
    } finally {
      if (identical(_inflight[url], future)) _inflight.remove(url);
    }
  }

  /// 加载或解码失败时清除该 URL 的内存与磁盘缓存，强制下一次重新下载。
  ///
  /// 返回是否删除了磁盘缓存；仅当确实删除了损坏缓存时才清空 Flutter 的
  /// ImageCache，避免普通网络抖动导致整页图片重新解码闪烁。
  static Future<bool> invalidate(String url) async {
    if (url.isEmpty) return false;
    _memory.remove(url);
    final dir = await _tryCacheDir();
    if (dir == null) return false;
    final file = _fileOf(dir, url);
    var removed = false;
    try {
      if (await file.exists()) {
        await file.delete();
        removed = true;
      }
    } catch (_) {}
    if (removed) _clearImageCache();
    return removed;
  }

  /// 清空全部封面缓存（设置页「清除缓存」/ `CacheManager.emptyCache`）。
  static Future<void> clear() async {
    _memory.clear();
    final dir = await _tryCacheDir();
    if (dir != null) {
      try {
        await for (final entity in dir.list()) {
          if (entity is io.File) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      } catch (_) {}
    }
    _clearImageCache();
  }

  static void _clearImageCache() {
    try {
      PaintingBinding.instance.imageCache.clear();
    } catch (_) {}
  }

  static void _remember(String url, File file) {
    _memory.remove(url);
    while (_memory.length >= maxCachedFiles) {
      _memory.remove(_memory.keys.first);
    }
    _memory[url] = file;
  }

  static Future<File> _fetchAndDecrypt(String url) async {
    final dir = await _coverDir();
    final file = _fileOf(dir, url);

    // 冷启动的磁盘命中：同样做完整校验，不合法则删除后重新拉取
    if (await _isValidCachedFile(file)) {
      file.setLastModified(DateTime.now()).ignore();
      return _fs.file(file.path);
    }
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}

    final dio = GetIt.I<Dio>();
    final resp = await dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        headers: const {
          'Referer': HgApiConfig.referer,
          'User-Agent': 'HuangguoFlutter/1.0',
          'Accept': 'image/*,*/*;q=0.8',
        },
        sendTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 12),
      ),
    );
    final raw = Uint8List.fromList(resp.data ?? const <int>[]);
    if (raw.isEmpty) throw StateError('empty cover body');
    final plain = await GetIt.I<CoverImageCrypto>().decrypt(raw);

    return _writeValidated(dir, url, plain);
  }

  /// 写入已解密的完整图片字节（供下载流程与 `putFile` 复用）。
  static Future<File> putBytes(String url, Uint8List plain) async {
    final dir = await _coverDir();
    return _writeValidated(dir, url, plain);
  }

  static Future<File> _writeValidated(
    io.Directory dir,
    String url,
    Uint8List plain,
  ) async {
    final file = _fileOf(dir, url);
    // 只有完整且引擎可解码的图片才允许缓存：杜绝首次失败产生
    // 「文件头正确但内容损坏」的永久坏缓存。
    if (!_isCompleteImage(plain)) {
      throw const FormatException('incomplete cover image');
    }
    if (verifyDecode) await _verifyDecodable(plain);

    // 原子落盘：每次请求独立临时文件 + flush 后再 rename，
    // 避免并发/淘汰误删共享 .tmp，或图片组件读到半写入的缓存文件。
    final temp = io.File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    _writingTemps.add(temp.path);
    try {
      await temp.writeAsBytes(plain, flush: true);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      await temp.rename(file.path);
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    } finally {
      _writingTemps.remove(temp.path);
    }
    unawaited(_pruneCache(dir));
    return _fs.file(file.path);
  }

  /// 落盘前用引擎真实解码校验，截断/损坏图片直接抛错不写缓存。
  static Future<void> _verifyDecodable(Uint8List bytes) async {
    // ImmutableBuffer.fromUint8List 会接管传入缓冲区，这里必须传副本，
    // 否则后续 writeAsBytes 使用原 Uint8List 会失败。
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      Uint8List.fromList(bytes),
    );
    final codec = await PaintingBinding.instance.instantiateImageCodecWithSize(
      buffer,
    );
    codec.dispose();
  }

  /// 校验文件头（JPEG / PNG / GIF / WebP）。
  static bool _hasImageSignature(List<int> b) {
    if (b.length < _headerBytes) return false;
    if (b[0] == 0xff && b[1] == 0xd8 && b[2] == 0xff) return true;
    if (b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4e &&
        b[3] == 0x47 &&
        b[4] == 0x0d &&
        b[5] == 0x0a &&
        b[6] == 0x1a &&
        b[7] == 0x0a) {
      return true;
    }
    if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x38) {
      return true;
    }
    if (b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 &&
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// 校验整段图片字节的结束标记/长度，剔除仅有魔数的截断图。
  static bool _isCompleteImage(Uint8List b) {
    if (b.length <= 32 || !_hasImageSignature(b)) return false;
    return _hasImageEnding(b, b, b.length);
  }

  /// [head] 至少 [_headerBytes] 字节，[tail] 为文件尾部最多 32 字节。
  static bool _hasImageEnding(List<int> head, List<int> tail, int size) {
    // JPEG: 以 FFD9 结束
    if (head[0] == 0xff && head[1] == 0xd8) {
      return tail.length >= 2 &&
          tail[tail.length - 2] == 0xff &&
          tail[tail.length - 1] == 0xd9;
    }
    // PNG: ... [00 00 00 00] IEND [CRC32] + 至多少量填充
    if (head[0] == 0x89 && head[1] == 0x50) {
      final i = tail.length - 8;
      return i >= 4 &&
          tail[i] == 0x49 &&
          tail[i + 1] == 0x45 &&
          tail[i + 2] == 0x4e &&
          tail[i + 3] == 0x44 &&
          tail[i - 1] == 0 &&
          tail[i - 2] == 0 &&
          tail[i - 3] == 0 &&
          tail[i - 4] == 0;
    }
    // GIF: 以 0x3B 作为 trailer（允许尾部少量填充）
    if (head[0] == 0x47 && head[1] == 0x49) {
      for (var i = tail.length - 1; i >= 0; i--) {
        if (tail[i] == 0x3b) return true;
      }
      return false;
    }
    // WebP: RIFF 声明长度 + 8 与实际文件大小一致（允许少量填充）
    final declared =
        head[4] | (head[5] << 8) | (head[6] << 16) | (head[7] << 24);
    return declared >= 12 && declared + 8 <= size && size - (declared + 8) <= 16;
  }

  /// 磁盘缓存命中校验：同时检查文件头与尾部结束标记，避免读取截断/损坏文件。
  static Future<bool> _isValidCachedFile(io.File file) async {
    io.RandomAccessFile? raf;
    try {
      final stat = await file.stat();
      if (stat.size <= 32) return false;
      raf = await file.open(mode: io.FileMode.read);
      final head = await raf.read(_headerBytes);
      if (!_hasImageSignature(head)) return false;
      final tailStart = stat.size > 32 ? stat.size - 32 : 0;
      await raf.setPosition(tailStart);
      final tail = await raf.read(32);
      return _hasImageEnding(head, tail, stat.size);
    } catch (_) {
      return false;
    } finally {
      try {
        await raf?.close();
      } catch (_) {}
    }
  }

  static Future<io.Directory?> _tryCacheDir() async {
    try {
      final custom = cacheDirProvider;
      final tmp = custom != null ? await custom() : await getTemporaryDirectory();
      return io.Directory('${tmp.path}/hg_covers');
    } catch (_) {
      return null;
    }
  }

  static Future<io.Directory> _coverDir() async {
    final dir = await _tryCacheDir();
    if (dir == null) throw StateError('cannot resolve cover cache directory');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<void> _pruneCache(io.Directory dir) async {
    try {
      final files = <io.File>[];
      final staleTemps = <io.File>[];
      await for (final entity in dir.list()) {
        if (entity is! io.File) continue;
        if (entity.path.endsWith('.tmp')) {
          if (!_writingTemps.contains(entity.path)) staleTemps.add(entity);
        } else if (entity.path.endsWith('.img')) {
          files.add(entity);
        }
      }
      // 清理上次进程中断遗留的 .tmp（旧实现固定名 .tmp 也可能残留）
      for (final temp in staleTemps) {
        try {
          await temp.delete();
        } catch (_) {}
      }
      if (files.length <= maxCachedFiles) return;
      final stats = <io.File, DateTime>{};
      for (final f in files) {
        try {
          stats[f] = (await f.stat()).modified;
        } catch (_) {}
      }
      final oldest = stats.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final toDelete = oldest.length - maxCachedFiles;
      for (var i = 0; i < toDelete; i++) {
        final path = oldest[i].key.path;
        try {
          await oldest[i].key.delete();
          _memory.removeWhere((_, f) => f.path == path);
        } catch (_) {}
      }
    } catch (_) {}
  }
}

/// 兼容旧的 ImageProvider 用法（内部复用 [HgCoverStore] 的解密缓存）。
class HgCoverImageProvider extends ImageProvider<HgCoverImageProvider> {
  HgCoverImageProvider(this.url);

  final String url;

  @override
  Future<HgCoverImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HgCoverImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    HgCoverImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadCodec(key, decode),
      scale: 1.0,
      debugLabel: key.url,
    );
  }

  Future<ui.Codec> _loadCodec(
    HgCoverImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    try {
      final file = await HgCoverStore.cachedFile(key.url);
      final bytes = await io.File(file.path).readAsBytes();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return await decode(buffer);
    } catch (_) {
      // 解码/读取失败时剔除坏缓存，避免下一次仍命中同一文件
      await HgCoverStore.invalidate(key.url);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is HgCoverImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

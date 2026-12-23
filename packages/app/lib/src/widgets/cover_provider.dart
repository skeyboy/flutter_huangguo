import 'dart:async';
import 'dart:io' as io;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:path_provider/path_provider.dart';

/// 加密封面下载与解密缓存（供 [CachedNetworkImage] 的自定义 CacheManager 使用）：
/// 下载 → AES-128-CBC 解密（`core/CoverImageCrypto`）→ 落盘 → 返回解码后的 PNG/JPEG 文件。
///
/// CDN 封面为密文二进制，直接交给 `Image.network` 会花屏；
/// 同一 URL 的并发请求合并到 [_inflight]，避免列表快速滑动时重复下载。
/// 磁盘缓存上限 300 张，超出时按最后修改时间淘汰最旧文件。
class HgCoverStore {
  HgCoverStore._();

  static const int maxCachedFiles = 300;
  static final Map<String, Future<File>> _inflight = {};
  static final Map<String, File> _memory = {};
  static const LocalFileSystem _fs = LocalFileSystem();

  /// 获取解密后的本地封面文件（缓存命中则直接返回，不再走网络）。
  static Future<File> cachedFile(String url) async {
    final memoryFile = _memory[url];
    if (memoryFile != null && await memoryFile.exists()) {
      return memoryFile;
    }
    _memory.remove(url);

    final existing = _inflight[url];
    if (existing != null) return existing;
    final future = _fetchAndDecrypt(url);
    _inflight[url] = future;
    try {
      final file = await future;
      _remember(url, file);
      return file;
    } finally {
      _inflight.remove(url);
    }
  }

  static void _remember(String url, File file) {
    if (_memory.length >= maxCachedFiles) {
      _memory.remove(_memory.keys.first);
    }
    _memory[url] = file;
  }

  static Future<File> _fetchAndDecrypt(String url) async {
    final dir = await _coverDir();
    final name = '${url.hashCode.toRadixString(16)}_${url.length}';
    final io.File file = io.File('${dir.path}/$name.img');
    try {
      if (await file.exists()) {
        final stat = await file.stat();
        if (stat.size > 32) {
          // 命中时刷新访问时间，配合 LRU 淘汰
          file.setLastModified(DateTime.now()).ignore();
          return _fs.file(file.path);
        }
      }
    } catch (_) {
      // 缓存不可用时回退网络
    }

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
    final raw = Uint8List.fromList(resp.data ?? const []);
    if (raw.isEmpty) throw StateError('empty cover body');
    final plain = await GetIt.I<CoverImageCrypto>().decrypt(raw);
    try {
      await file.writeAsBytes(plain); // 不 flush，避免卡顿 IO isolate
      unawaited(_pruneCache(dir));
    } catch (_) {
      // 缓存写入失败不影响展示
    }
    return _fs.file(file.path);
  }

  static Future<io.Directory> _coverDir() async {
    final tmp = await getTemporaryDirectory();
    final dir = io.Directory('${tmp.path}/hg_covers');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<void> _pruneCache(io.Directory dir) async {
    try {
      final files = <io.File>[];
      await for (final entity in dir.list()) {
        if (entity is io.File) files.add(entity);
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
        try {
          await oldest[i].key.delete();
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
    final file = await HgCoverStore.cachedFile(key.url);
    final bytes = await io.File(file.path).readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is HgCoverImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

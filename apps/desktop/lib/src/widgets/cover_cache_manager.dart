import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'cover_provider.dart';

/// 将 `cached_network_image` 接到加密封面解密缓存的桥接管理器。
///
/// 直接实现 [BaseCacheManager]（而非 [CacheManager]）：后者的构造函数会
/// 初始化一套完全用不到的 SQLite 索引库，而本项目的解密封面由
/// [HgCoverStore] 独立按 SHA-256 文件名管理磁盘缓存。
/// 所有读取/淘汰入口均指向 [HgCoverStore]，避免 `evictFromCache`、
/// `removeFile`、`emptyCache` 操作到错误的缓存目录。
class HgCoverCacheManager implements BaseCacheManager {
  HgCoverCacheManager._();

  static final HgCoverCacheManager instance = HgCoverCacheManager._();

  static const _validity = Duration(days: 7);

  String _key(String url, String? key) => key ?? url;

  FileInfo _info(String url, File file) => FileInfo(
        file,
        FileSource.Cache,
        DateTime.now().add(_validity),
        url,
      );

  @override
  Future<File> getSingleFile(
    String url, {
    String? key,
    Map<String, String>? headers,
  }) {
    return HgCoverStore.cachedFile(_key(url, key));
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    final effectiveKey = _key(url, key);
    final file = await HgCoverStore.cachedFile(effectiveKey);
    yield _info(effectiveKey, file);
  }

  @override
  @Deprecated('Prefer to use the new getFileStream method')
  Stream<FileInfo> getFile(
    String url, {
    String? key,
    Map<String, String>? headers,
  }) {
    return getFileStream(url, key: key, headers: headers)
        .where((r) => r is FileInfo)
        .cast<FileInfo>();
  }

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) async {
    final effectiveKey = _key(url, key);
    if (force) await HgCoverStore.invalidate(effectiveKey);
    return _info(effectiveKey, await HgCoverStore.cachedFile(effectiveKey));
  }

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async {
    final file = HgCoverStore.peekCachedFile(key);
    return file == null ? null : _info(key, file);
  }

  @override
  Future<FileInfo?> getFileFromMemory(String key) => getFileFromCache(key);

  @override
  Future<File> putFile(
    String url,
    Uint8List fileBytes, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) {
    return HgCoverStore.putBytes(_key(url, key), fileBytes);
  }

  @override
  Future<File> putFileStream(
    String url,
    Stream<List<int>> source, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) async {
    final bytes = await source.fold<List<int>>(<int>[], (acc, chunk) {
      acc.addAll(chunk);
      return acc;
    });
    return putFile(
      url,
      Uint8List.fromList(bytes),
      key: key,
      eTag: eTag,
      maxAge: maxAge,
      fileExtension: fileExtension,
    );
  }

  /// `CachedNetworkImage.evictFromCache` 会调用此方法；必须同步清理
  /// [HgCoverStore] 的真实磁盘缓存，否则损坏文件会一直残留。
  @override
  Future<void> removeFile(String key) async {
    await HgCoverStore.invalidate(key);
  }

  @override
  Future<void> emptyCache() => HgCoverStore.clear();

  @override
  Future<void> dispose() async {}
}

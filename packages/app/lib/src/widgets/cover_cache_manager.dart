import 'package:file/file.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'cover_provider.dart';

/// 将 `cached_network_image` 接到加密封面解密缓存的桥接管理器。
///
/// CDN 返回的是 AES-CBC 密文，不能直接交给默认的 HTTP 缓存管理器；
/// 覆写 [getSingleFile] / [getFileStream] 后，`CachedNetworkImage` 负责
/// 占位图、淡入、内存降采样与列表复用，[HgCoverStore] 负责加密下载与磁盘缓存。
class HgCoverCacheManager extends CacheManager {
  static final HgCoverCacheManager instance = HgCoverCacheManager._();

  HgCoverCacheManager._()
      : super(Config(
          'hg_cover_cache',
          stalePeriod: const Duration(days: 7),
          maxNrOfCacheObjects: 300,
        ));

  static const _validity = Duration(days: 7);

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
  }) async {
    return HgCoverStore.cachedFile(url);
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    final file = await HgCoverStore.cachedFile(url);
    yield _info(url, file);
  }
}

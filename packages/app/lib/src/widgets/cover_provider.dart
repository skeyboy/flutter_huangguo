import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:path_provider/path_provider.dart';

/// 加密封面图片加载器：
/// 下载 → AES-128-CBC 解密（core/CoverImageCrypto）→ 落盘缓存 → 交给 Flutter 解码。
///
/// CDN 上的封面是密文二进制，直接交给 Image.network 会花屏/裂图。
/// 同一 URL 并发请求合并；解密结果写入临时目录 `hg_covers/`，二次进入免重复下载。
class HgCoverImageProvider extends ImageProvider<HgCoverImageProvider> {
  HgCoverImageProvider(this.url);

  final String url;

  static final Map<String, Future<Uint8List>> _inflight = {};

  @override
  Future<HgCoverImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HgCoverImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
      HgCoverImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadCodec(key, decode),
      scale: 1.0,
      debugLabel: key.url,
    );
  }

  Future<ui.Codec> _loadCodec(
      HgCoverImageProvider key, ImageDecoderCallback decode) async {
    final bytes = await _loadBytes(key.url);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  static Future<Uint8List> _loadBytes(String url) {
    final existing = _inflight[url];
    if (existing != null) return existing;
    final future = _fetchAndDecrypt(url);
    _inflight[url] = future;
    future.whenComplete(() {
      _inflight.remove(url);
    }).ignore();
    return future;
  }

  static Future<Uint8List> _fetchAndDecrypt(String url) async {
    Directory? dir;
    File? file;
    try {
      final tmp = await getTemporaryDirectory();
      dir = Directory('${tmp.path}/hg_covers');
      final name = '${url.hashCode.toRadixString(16)}_${url.length}';
      file = File('${dir.path}/$name.img');
      if (await file.exists()) {
        final cached = await file.readAsBytes();
        if (cached.length > 32) return cached;
      }
    } catch (_) {
      file = null;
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
        sendTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final raw = Uint8List.fromList(resp.data ?? const []);
    if (raw.isEmpty) {
      throw StateError('empty cover body');
    }
    final crypto = GetIt.I<CoverImageCrypto>();
    final plain = await crypto.decrypt(raw);
    if (file != null && dir != null) {
      try {
        if (!await dir.exists()) await dir.create(recursive: true);
        await file.writeAsBytes(plain, flush: true);
      } catch (_) {
        // 缓存失败不影响展示
      }
    }
    return plain;
  }

  @override
  bool operator ==(Object other) =>
      other is HgCoverImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

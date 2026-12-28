import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==',
);

Uint8List _jpeg() => Uint8List.fromList([0xff, 0xd8, 0xff, ...List<int>.filled(64, 1)]);

void main() {
  group('视频自带 poster URL 与 HLS 元数据', () {
    test('posterUrl 优先于关键帧并写入缓存', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = 200;
        req.response.add(_png);
        await req.response.close();
      });
      final dir = await Directory.systemTemp.createTemp('hg_poster_src_');
      addTearDown(() async {
        await dir.delete(recursive: true);
      });
      var keyframeCalls = 0;
      final cache = VideoPosterCache(
        directory: dir,
        posterUrlResolver: (_, {required Duration timeout}) async => null,
        fetcher: (url, {required Duration timeout}) async {
          keyframeCalls++;
          return _jpeg();
        },
      );
      addTearDown(cache.dispose);
      final posterUrl = 'http://127.0.0.1:${server.port}/poster.png';
      final bytes = await cache.get(
        'https://cdn.example.com/with-poster.m3u8',
        posterUrl: posterUrl,
      );
      expect(bytes, _png);
      expect(keyframeCalls, 0);
      expect(cache.peek('https://cdn.example.com/with-poster.m3u8'), _png);
    });

    test('解析 #EXT-X-IMAGE-STREAM-INF 指向的图片播放列表', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = 200;
        if (req.uri.path == '/master.m3u8') {
          req.response.write('#EXTM3U\n'
              '#EXT-X-IMAGE-STREAM-INF:BANDWIDTH=10000,RESOLUTION=540x960,'
              'CODECS="avc1.42e01e",URI="thumbs.m3u8"\n'
              '#EXT-X-STREAM-INF:BANDWIDTH=800000\n'
              'video.m3u8\n');
        } else if (req.uri.path == '/thumbs.m3u8') {
          req.response.write('#EXTM3U\n#EXTINF:10.0,\nthumb0001.jpg\n');
        } else {
          req.response.add(_png);
        }
        await req.response.close();
      });
      final url = await VideoPosterSource.resolvePosterUrl(
        'http://127.0.0.1:${server.port}/master.m3u8',
      );
      // 图片播放列表本身不是图片：继续取首个 #EXTINF 媒体 URI 才能 fetchImage。
      expect(url, 'http://127.0.0.1:${server.port}/thumb0001.jpg');
      expect(await VideoPosterSource.fetchImage(url!), _png);
    });

    test('解析自定义 #EXT-X-POSTER 标签；非 HLS 返回 null', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = 200;
        if (req.uri.path.endsWith('.m3u8')) {
          req.response.write('#EXTM3U\n#EXT-X-POSTER:URI="poster.png"\n');
        } else {
          req.response.add(_png);
        }
        await req.response.close();
      });
      final base = 'http://127.0.0.1:${server.port}/v/index.m3u8';
      final resolved = await VideoPosterSource.resolvePosterUrl(base);
      expect(resolved, 'http://127.0.0.1:${server.port}/v/poster.png');
      expect(await VideoPosterSource.fetchImage(resolved!), _png);
      expect(await VideoPosterSource.resolvePosterUrl('https://a.com/v.mp4'), isNull);
    });
  });
}

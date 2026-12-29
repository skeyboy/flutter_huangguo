import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

void main() {
  group('HlsPlaylist', () {
    const proxyBase = 'http://127.0.0.1:9999/hls/seg.ts?u=';

    String proxy(String abs) => '$proxyBase${Uri.encodeQueryComponent(abs)}';

    test('rewrites segment, key, map and nested playlist URIs', () {
      const playlist =
          '#EXTM3U\n'
          '#EXT-X-VERSION:7\n'
          '#EXT-X-KEY:METHOD=AES-128,URI="key.bin",IV=0x1\n'
          '#EXT-X-SESSION-KEY:METHOD=AES-128,URI="https://keys.example.com/k"\n'
          '#EXT-X-MAP:URI="init.mp4"\n'
          '#EXTINF:5.0,\n'
          'seg0.ts\n'
          '#EXTINF:5.0,\n'
          'https://cdn.example.com/abs/seg1.ts?sign=1\n'
          '#EXTINF:5.0,\n'
          'sub/seg2.ts\n';
      final rewritten = HlsPlaylist.rewrite(
        playlist,
        Uri.parse('https://origin.example.com/path/index.m3u8?t=1'),
        proxy,
      );
      expect(
        rewritten,
        contains('URI="${proxy('https://origin.example.com/path/key.bin')}"'),
      );
      expect(
        rewritten,
        contains('URI="${proxy('https://keys.example.com/k')}"'),
      );
      expect(
        rewritten,
        contains('URI="${proxy('https://origin.example.com/path/init.mp4')}"'),
      );
      expect(
        rewritten,
        contains(proxy('https://origin.example.com/path/seg0.ts')),
      );
      expect(
        rewritten,
        contains(proxy('https://cdn.example.com/abs/seg1.ts?sign=1')),
      );
      expect(
        rewritten,
        contains(proxy('https://origin.example.com/path/sub/seg2.ts')),
      );
      expect(rewritten.startsWith('#EXTM3U\n'), isTrue);
    });

    test('keeps non-http schemes untouched', () {
      const playlist =
          '#EXTM3U\n'
          '#EXT-X-KEY:METHOD=SAMPLE-AES,URI="skd://fairplay-key"\n'
          '#EXTINF:5.0,\n'
          'data:text/plain;base64,AAAA\n';
      final rewritten = HlsPlaylist.rewrite(
        playlist,
        Uri.parse('https://origin.example.com/index.m3u8'),
        proxy,
      );
      expect(rewritten, contains('URI="skd://fairplay-key"'));
      expect(rewritten, contains('data:text/plain;base64,AAAA'));
    });

    test('sorts master variants by bandwidth and picks resources', () {
      const master =
          '#EXTM3U\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360\n'
          'low/index.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2400000,RESOLUTION=1280x720\n'
          'high/index.m3u8\n';
      expect(HlsPlaylist.isMaster(master), isTrue);
      final variants = HlsPlaylist.variants(
        master,
        Uri.parse('https://origin.example.com/vod/master.m3u8'),
      );
      expect(variants.map((v) => v.bandwidth).toList(), [2400000, 800000]);
      expect(
        variants.first.uri.toString(),
        'https://origin.example.com/vod/high/index.m3u8',
      );

      final selected = HlsPlaylist.selectVariants(variants, 2);
      expect(selected.map((u) => u.path).toList(), [
        '/vod/high/index.m3u8',
        '/vod/low/index.m3u8',
      ]);

      const media =
          '#EXTM3U\n'
          '#EXT-X-KEY:METHOD=AES-128,URI="enc.key"\n'
          '#EXT-X-MAP:URI="init.mp4"\n'
          '#EXTINF:5,\nseg0.ts\n'
          '#EXTINF:5,\nseg1.ts\n'
          '#EXTINF:5,\nseg2.ts\n';
      final resources = HlsPlaylist.resources(
        media,
        Uri.parse('https://origin.example.com/vod/high/index.m3u8'),
        maxSegments: 2,
      );
      expect(resources.map((u) => u.toString()).toList(), [
        'https://origin.example.com/vod/high/enc.key',
        'https://origin.example.com/vod/high/init.mp4',
        'https://origin.example.com/vod/high/seg0.ts',
        'https://origin.example.com/vod/high/seg1.ts',
      ]);
    });
  });

  group('HgHlsProxy', () {
    late HttpServer origin;
    late String originBase;
    late Directory tempDir;
    late Map<String, int> hits;
    late Set<String> failOnce;
    late HgHlsProxy proxy;

    final keyBytes = [1, 2, 3, 4];

    Future<void> handleOrigin(HttpRequest request) async {
      final path = request.uri.path;
      hits[path] = (hits[path] ?? 0) + 1;
      final response = request.response;
      if (failOnce.remove(path)) {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
        return;
      }
      if (path == '/master.m3u8') {
        response.headers.contentType = ContentType(
          'application',
          'vnd.apple.mpegurl',
        );
        response.write(
          '#EXTM3U\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=800000\n'
          'low/index.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2400000\n'
          'high/index.m3u8\n',
        );
      } else if (path == '/high/index.m3u8') {
        response.headers.contentType = ContentType(
          'application',
          'vnd.apple.mpegurl',
        );
        response.write(
          '#EXTM3U\n'
          '#EXT-X-KEY:METHOD=AES-128,URI="enc.key"\n'
          '#EXTINF:5,\nseg0.ts\n'
          '#EXTINF:5,\nseg1.ts\n'
          '#EXTINF:5,\nseg2.ts\n',
        );
      } else if (path == '/high/enc.key') {
        response.add(keyBytes);
      } else if (path.startsWith('/high/seg') && path.endsWith('.ts')) {
        final index =
            int.tryParse(path.substring('/high/seg'.length, path.length - 3)) ??
            0;
        response.add(List<int>.filled(64 + index, 7 + index));
      } else if (path == '/low/index.m3u8') {
        response.write('#EXTM3U\n#EXTINF:5,\nlow.ts\n');
      } else if (path == '/low/low.ts') {
        response.add(List<int>.filled(32, 5));
      } else {
        response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    }

    setUp(() async {
      hits = {};
      failOnce = {};
      tempDir = await Directory.systemTemp.createTemp('hg_hls_proxy_test');
      origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      originBase = 'http://127.0.0.1:${origin.port}';
      origin.listen((request) {
        handleOrigin(request);
      });
      proxy = HgHlsProxy(cacheDir: tempDir);
      await proxy.start();
    });

    tearDown(() async {
      await proxy.dispose();
      await origin.close(force: true);
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });

    test('prefetch caches multi-variant manifests, key and bounded segments, and both variants serve from cache', () async {
      final sourceUrl = '$originBase/master.m3u8';
      final result = await proxy.prefetch(sourceUrl, maxSegments: 2);
      expect(result.complete, isTrue);
      expect(result.aborted, isFalse);
      expect(result.failedCount, 0);

      // master + 高低码率媒体清单 + key + 高码率 2 分片 + 低码率首个分片
      expect(hits['/master.m3u8'], 1);
      expect(hits['/high/index.m3u8'], 1);
      expect(hits['/low/index.m3u8'], 1);
      expect(hits['/high/enc.key'], 1);
      expect(hits['/high/seg0.ts'], 1);
      expect(hits['/high/seg1.ts'], 1);
      expect(hits['/high/seg2.ts'], isNull);
      expect(hits['/low/low.ts'], 1);
      expect(proxy.cachedResourceCount, 7);

      final client = HttpClient();
      try {
        // 模拟 libmpv：先取重写后的 master 清单
        final master = await _getText(client, proxy.proxyUrlFor(sourceUrl));
        expect(master, contains('#EXT-X-STREAM-INF'));
        final masterLines = master.split('\n').map((l) => l.trim()).toList();
        final variantProxyUrls = <String>[];
        for (var i = 0; i < masterLines.length; i++) {
          if (masterLines[i].contains('#EXT-X-STREAM-INF')) {
            variantProxyUrls.add(masterLines[i + 1]);
          }
        }
        expect(variantProxyUrls.length, 2);

        final highProxyUrl = variantProxyUrls.firstWhere(
          (u) =>
              Uri.parse(u).queryParameters['u']?.endsWith('/high/index.m3u8') ==
              true,
        );
        final lowProxyUrl = variantProxyUrls.firstWhere(
          (u) =>
              Uri.parse(u).queryParameters['u']?.endsWith('/low/index.m3u8') ==
              true,
        );

        // 低/高码率清单都已缓存，直接请求不再回源
        final highMedia = await _getText(client, highProxyUrl);
        final lowMedia = await _getText(client, lowProxyUrl);
        expect(highMedia, contains('URI="http://127.0.0.1:'));
        expect(lowMedia, contains('low.ts'));
        expect(
          Uri.parse(highProxyUrl).queryParameters['u'],
          '$originBase/high/index.m3u8',
        );
        expect(
          Uri.parse(lowProxyUrl).queryParameters['u'],
          '$originBase/low/index.m3u8',
        );

        final uriMatch = RegExp(r'URI="([^"]+)"').firstMatch(highMedia);
        expect(uriMatch, isNotNull);
        final keyResp = await _getBytes(client, uriMatch!.group(1)!);
        expect(keyResp, keyBytes);

        final highSegmentUrls = highMedia
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty && !l.startsWith('#'))
            .toList();
        expect(highSegmentUrls.length, 3);
        for (var i = 0; i < 2; i++) {
          final bytes = await _getBytes(client, highSegmentUrls[i]);
          expect(bytes, List<int>.filled(64 + i, 7 + i));
        }
        // 第 3 个分片未预取：经代理按需回源并缓存
        expect(hits['/high/seg2.ts'], isNull);
        final third = await _getBytes(client, highSegmentUrls[2]);
        expect(third, List<int>.filled(66, 9));
        expect(hits['/high/seg2.ts'], 1);

        final lowSegmentUrl = lowMedia
            .split('\n')
            .map((l) => l.trim())
            .firstWhere((l) => l.isNotEmpty && !l.startsWith('#'));
        expect(await _getBytes(client, lowSegmentUrl), List<int>.filled(32, 5));

        // 已验证预取过的资源均未再次回源
        expect(hits['/master.m3u8'], 1);
        expect(hits['/high/index.m3u8'], 1);
        expect(hits['/low/index.m3u8'], 1);
        expect(hits['/high/enc.key'], 1);
        expect(hits['/high/seg0.ts'], 1);
        expect(hits['/high/seg1.ts'], 1);
        expect(hits['/low/low.ts'], 1);
      } finally {
        client.close(force: true);
      }
    });

    test(
      'prefetch reports unreachable url as failed without throwing',
      () async {
        final result = await proxy.prefetch('$originBase/does-not-exist.m3u8');
        expect(result.manifestOk, isFalse);
        expect(result.complete, isFalse);
        expect(result.failedCount, 1);
        expect(proxy.isRunning, isTrue);
      },
    );

    test('partial failure reports incomplete and retry only fetches missing resources', () async {
      final sourceUrl = '$originBase/master.m3u8';
      failOnce.add('/high/seg1.ts');
      final first = await proxy.prefetch(sourceUrl, maxSegments: 2);
      expect(first.manifestOk, isTrue);
      expect(first.complete, isFalse);
      expect(first.failedTargets, contains('$originBase/high/seg1.ts'));
      expect(hits['/master.m3u8'], 1);
      expect(hits['/high/seg0.ts'], 1);
      expect(hits['/high/seg1.ts'], 1);

      final second = await proxy.prefetch(sourceUrl, maxSegments: 2);
      expect(second.complete, isTrue);
      expect(second.failedTargets, isEmpty);
      // 已成功资源走缓存不再回源，只补抓失败分片
      expect(hits['/master.m3u8'], 1);
      expect(hits['/high/index.m3u8'], 1);
      expect(hits['/low/index.m3u8'], 1);
      expect(hits['/high/enc.key'], 1);
      expect(hits['/high/seg0.ts'], 1);
      expect(hits['/low/low.ts'], 1);
      expect(hits['/high/seg1.ts'], 2);
    });

    test(
      'persistent index reuses valid cached resources across proxy restarts',
      () async {
        final sourceUrl = '$originBase/master.m3u8';
        final source = await proxy.prefetch(sourceUrl, maxSegments: 2);
        expect(source.complete, isTrue);
        final beforeRestart = Map<String, int>.of(hits);
        await proxy.dispose();

        proxy = HgHlsProxy(cacheDir: tempDir);
        await proxy.start();
        expect(proxy.cachedResourceCount, 7);

        final client = HttpClient();
        try {
          final master = await _getText(client, proxy.proxyUrlFor(sourceUrl));
          expect(master, contains('#EXT-X-STREAM-INF'));
          final masterLines = master.split('\n').map((l) => l.trim()).toList();
          final highIndex = masterLines.indexWhere(
            (l) => l.contains('BANDWIDTH=2400000'),
          );
          expect(highIndex, greaterThanOrEqualTo(0));
          final highProxyUrl = masterLines[highIndex + 1];
          final highMedia = await _getText(client, highProxyUrl);
          expect(highMedia, contains('URI="http://127.0.0.1:'));
          final segmentUrl = highMedia
              .split('\n')
              .map((l) => l.trim())
              .firstWhere((l) => l.isNotEmpty && !l.startsWith('#'));
          expect(await _getBytes(client, segmentUrl), List<int>.filled(64, 7));
          expect(
            await _getBytes(
              client,
              proxy.proxyUrlFor('$originBase/low/low.ts'),
            ),
            List<int>.filled(32, 5),
          );
          // 跨实例重启后全部命中磁盘缓存，不应新增任何源站请求
          expect(hits, beforeRestart);
        } finally {
          client.close(force: true);
        }
      },
    );

    test('过期的 m3u8 清单回源刷新，分片仍命中磁盘缓存', () async {
      final sourceUrl = '$originBase/master.m3u8';
      await proxy.prefetch(sourceUrl, maxSegments: 2);
      expect(hits['/master.m3u8'], 1);
      await proxy.dispose();

      // 签名 key / 分片地址带时效：清单超过 maxManifestAge 必须重新回源
      proxy = HgHlsProxy(
        cacheDir: tempDir,
        maxManifestAge: Duration.zero,
      );
      await proxy.start();

      final client = HttpClient();
      try {
        final master = await _getText(client, proxy.proxyUrlFor(sourceUrl));
        expect(master, contains('#EXT-X-STREAM-INF'));
        expect(hits['/master.m3u8'], 2);
        final masterLines = master.split('\n').map((l) => l.trim()).toList();
        final idx =
            masterLines.indexWhere((l) => l.contains('BANDWIDTH=2400000'));
        final highProxyUrl = masterLines[idx + 1];
        final highMedia = await _getText(client, highProxyUrl);
        expect(highMedia, contains('URI="http://127.0.0.1:'));
        expect(hits['/high/index.m3u8'], 2);
        // 分片缓存不受清单 TTL 影响，不额外回源
        expect(hits['/high/seg0.ts'], 1);
      } finally {
        client.close(force: true);
      }
    });

    test('libmpv/ffmpeg 默认携带 Range 请求时清单仍重写、分片按 Range 切片', () async {
      final sourceUrl = '$originBase/master.m3u8';
      await proxy.prefetch(sourceUrl, maxSegments: 2);
      final client = HttpClient();
      try {
        // 清单：带 Range: bytes=0- 也必须返回完整的重写清单（不能透传上游）
        final masterResp = await _getWithRange(
          client,
          proxy.proxyUrlFor(sourceUrl),
          'bytes=0-',
        );
        expect(masterResp.statusCode, HttpStatus.ok);
        expect(masterResp.contentType, 'application/vnd.apple.mpegurl');
        final master = utf8.decode(masterResp.bytes);
        expect(master, contains('#EXT-X-STREAM-INF'));
        final masterLines = master.split('\n').map((l) => l.trim()).toList();
        final idx =
            masterLines.indexWhere((l) => l.contains('BANDWIDTH=2400000'));
        final highProxyUrl = masterLines[idx + 1];
        expect(highProxyUrl, startsWith('http://127.0.0.1:'));
        // 代理路径保留原资源文件名：ffmpeg HLS 解复用器按后缀判断分片类型
        expect(highProxyUrl, contains('/hls/index.m3u8?u='));

        final highResp = await _getWithRange(client, highProxyUrl, 'bytes=0-');
        expect(highResp.statusCode, HttpStatus.ok);
        final highMedia = utf8.decode(highResp.bytes);
        // 子清单里的 key / 分片 URI 同样必须指向本地代理
        expect(
          RegExp(r'URI="([^"]+)"').firstMatch(highMedia)!.group(1),
          startsWith('http://127.0.0.1:'),
        );
        final segmentUrl = highMedia
            .split('\n')
            .map((l) => l.trim())
            .firstWhere((l) => l.isNotEmpty && !l.startsWith('#'));
        expect(segmentUrl, startsWith('http://127.0.0.1:'));
        expect(segmentUrl, contains('/hls/seg0.ts?u='));

        // 分片：Range: bytes=0- 返回完整内容（206），不再回源
        expect(hits['/high/seg0.ts'], 1);
        final full = await _getWithRange(client, segmentUrl, 'bytes=0-');
        expect(full.statusCode, HttpStatus.partialContent);
        expect(full.contentRange, 'bytes 0-63/64');
        expect(full.bytes, List<int>.filled(64, 7));
        expect(hits['/high/seg0.ts'], 1);

        // 中段切片
        final mid = await _getWithRange(client, segmentUrl, 'bytes=10-19');
        expect(mid.statusCode, HttpStatus.partialContent);
        expect(mid.contentRange, 'bytes 10-19/64');
        expect(mid.bytes, List<int>.filled(10, 7));

        // 尾部范围
        final tail = await _getWithRange(client, segmentUrl, 'bytes=-4');
        expect(tail.statusCode, HttpStatus.partialContent);
        expect(tail.contentRange, 'bytes 60-63/64');
        expect(tail.bytes.length, 4);

        // 越界范围回 416
        final bad = await _getWithRange(client, segmentUrl, 'bytes=999-');
        expect(
          bad.statusCode,
          HttpStatus.requestedRangeNotSatisfiable,
        );
        expect(bad.contentRange, 'bytes */64');
      } finally {
        client.close(force: true);
      }
    });

    test('stops prefetching when shouldContinue returns false', () async {
      final result = await proxy.prefetch(
        '$originBase/master.m3u8',
        maxSegments: 3,
        shouldContinue: () {
          // 仅允许 master/子清单与密钥阶段，分片阶段中止
          final total = hits.values.fold<int>(0, (a, b) => a + b);
          return total < 3;
        },
      );
      expect(result.manifestOk, isTrue);
      expect(result.aborted, isTrue);
      expect(result.complete, isFalse);
      expect(hits['/high/seg0.ts'], isNull);
      expect(hits['/high/seg1.ts'], isNull);
      expect(hits['/low/low.ts'], isNull);
    });
  });
}

Future<String> _getText(HttpClient client, String url) async {
  final bytes = await _getBytes(client, url);
  return utf8.decode(bytes);
}

Future<List<int>> _getBytes(HttpClient client, String url) async {
  final request = await client.getUrl(Uri.parse(url));
  final response = await request.close();
  expect(response.statusCode, HttpStatus.ok);
  final builder = BytesBuilder(copy: false);
  await for (final chunk in response) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

Future<({int statusCode, String? contentType, String? contentRange, List<int> bytes})>
_getWithRange(HttpClient client, String url, String range) async {
  final request = await client.getUrl(Uri.parse(url));
  request.headers.set(HttpHeaders.rangeHeader, range);
  final response = await request.close();
  final builder = BytesBuilder(copy: false);
  await for (final chunk in response) {
    builder.add(chunk);
  }
  return (
    statusCode: response.statusCode,
    contentType: response.headers.contentType?.mimeType,
    contentRange: response.headers.value(HttpHeaders.contentRangeHeader),
    bytes: builder.takeBytes(),
  );
}

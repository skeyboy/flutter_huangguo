import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

void main() {
  group('parseQualityVariants', () {
    test('按分辨率从高到低解析 master 清单并去重同档位', () {
      const master =
          '#EXTM3U\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360,CODECS="avc1.4d401e"\n'
          'low/index.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2600000,RESOLUTION=1280x720,CODECS="avc1.64001f"\n'
          'high/index.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2400000,RESOLUTION=1280x720,CODECS="avc1.64001f"\n'
          'high_alt/index.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=5200000,RESOLUTION=1920x1080\n'
          'https://cdn.example.com/uhd/index.m3u8\n';
      final variants = parseQualityVariants(
        master,
        Uri.parse('https://origin.example.com/vod/master.m3u8'),
      );
      expect(variants.map((v) => v.label).toList(), ['1080P', '720P', '360P']);
      expect(variants.map((v) => v.key).toList(), ['1080p', '720p', '360p']);
      expect(variants.first.url, 'https://cdn.example.com/uhd/index.m3u8');
      expect(variants[1].bandwidth, 2600000);
      expect(variants[1].codecs, 'avc1.64001f');
      expect(
        variants[2].url,
        'https://origin.example.com/vod/low/index.m3u8',
      );
    });

    test('无 RESOLUTION 时按带宽降序生成真实码率档位', () {
      const master =
          '#EXTM3U\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=800000\nlow.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2400000\nhigh.m3u8\n';
      final variants = parseQualityVariants(
        master,
        Uri.parse('https://origin.example.com/master.m3u8'),
      );
      expect(variants.map((v) => v.label).toList(), ['2.4 Mbps', '0.8 Mbps']);
      expect(variants.map((v) => v.height).toList(), [null, null]);
    });

    test('单流清单不伪造可切换档位', () {
      const media =
          '#EXTM3U\n'
          '#EXT-X-KEY:METHOD=AES-128,URI="enc.key"\n'
          '#EXTINF:5,\nseg0.ts\n';
      expect(
        parseQualityVariants(
          media,
          Uri.parse('https://origin.example.com/index.m3u8'),
        ),
        isEmpty,
      );
    });
  });

  group('resolveQualityPlayUrl', () {
    const master = 'https://origin.example.com/master.m3u8';
    final variants = [
      const QualityVariant(
        key: '720p',
        url: 'https://origin.example.com/high/index.m3u8',
        label: '720P',
        height: 720,
      ),
      const QualityVariant(
        key: '360p',
        url: 'https://origin.example.com/low/index.m3u8',
        label: '360P',
        height: 360,
      ),
    ];
    String proxy(String url) => 'proxy?u=${Uri.encodeQueryComponent(url)}';

    test('自动档位与未知档位均回退 master 地址', () {
      expect(
        resolveQualityPlayUrl(
          masterUrl: master,
          variants: variants,
          selectedKey: kAutoQualityKey,
          toPlayableUrl: proxy,
        ),
        proxy(master),
      );
      expect(
        resolveQualityPlayUrl(
          masterUrl: master,
          variants: variants,
          selectedKey: 'missing',
          toPlayableUrl: proxy,
        ),
        proxy(master),
      );
    });

    test('命中真实档位时仅播放该变体清单', () {
      expect(
        resolveQualityPlayUrl(
          masterUrl: master,
          variants: variants,
          selectedKey: '360p',
          toPlayableUrl: proxy,
        ),
        proxy('https://origin.example.com/low/index.m3u8'),
      );
    });
  });

  test('HgHlsProxy.manifestVariants 从真实主清单解析多流档位', () async {
    final origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async => origin.close(force: true));
    origin.listen((request) {
      request.response.headers.contentType = ContentType(
        'application',
        'vnd.apple.mpegurl',
      );
      request.response.write(
        '#EXTM3U\n'
        '#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360\n'
        'low.m3u8\n'
        '#EXT-X-STREAM-INF:BANDWIDTH=2400000,RESOLUTION=1280x720\n'
        'high.m3u8\n',
      );
      unawaited(request.response.close());
    });
    final temp = await Directory.systemTemp.createTemp('hg_quality_');
    addTearDown(() async {
      if (temp.existsSync()) await temp.delete(recursive: true);
    });
    final proxy = HgHlsProxy(cacheDir: temp);
    await proxy.start();
    addTearDown(proxy.dispose);

    final variants = await proxy.manifestVariants(
      'http://127.0.0.1:${origin.port}/master.m3u8',
    );
    expect(variants.map((v) => v.label).toList(), ['720P', '360P']);
    expect(
      variants.first.url,
      'http://127.0.0.1:${origin.port}/high.m3u8',
    );
  });
}

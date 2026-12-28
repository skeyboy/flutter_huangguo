import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

/// 1x1 合法 PNG，供缓存与 widget 测试使用。
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==',
);

/// 合法 JPEG 头 + 填充（缓存层只校验魔数，不做完整解码）。
Uint8List _jpeg([int fill = 0]) => Uint8List.fromList([
      0xff,
      0xd8,
      0xff,
      ...List<int>.filled(64, fill),
    ]);

class _Harness {
  _Harness(this.dir, {DateTime Function()? now, int maxMemory = 24,
      int maxDiskBytes = 64 * 1024 * 1024, int maxDiskEntries = 120,
      Duration? maxAge, VideoPosterFetch? fetcher,
      VideoPosterUrlResolver? resolver})
      : cache = VideoPosterCache(
          directory: dir,
          maxMemoryEntries: maxMemory,
          maxDiskBytes: maxDiskBytes,
          maxDiskEntries: maxDiskEntries,
          maxAge: maxAge ?? const Duration(days: 7),
          fetchTimeout: const Duration(milliseconds: 300),
          fetcher: fetcher,
          posterUrlResolver: resolver ?? (_, {required Duration timeout}) async => null,
          now: now,
        );

  final Directory dir;
  final VideoPosterCache cache;

  Future<void> dispose() async {
    await cache.clear();
    cache.dispose();
  }
}

Future<_Harness> _make({
  DateTime Function()? now,
  int maxMemory = 24,
  int maxDiskBytes = 64 * 1024 * 1024,
  int maxDiskEntries = 120,
  Duration? maxAge,
  VideoPosterFetch? fetcher,
  VideoPosterUrlResolver? resolver,
}) async {
  final dir = await Directory.systemTemp.createTemp('hg_poster_test_');
  return _Harness(
    dir,
    now: now,
    maxMemory: maxMemory,
    maxDiskBytes: maxDiskBytes,
    maxDiskEntries: maxDiskEntries,
    maxAge: maxAge,
    fetcher: fetcher,
    resolver: resolver,
  );
}

void main() {
  group('VideoPosterCache.keyFor / 缓存 key', () {
    test('同地址确定性一致，不同集数/作品产生不同 key', () {
      final a = VideoPosterCache.keyFor(
        'https://cdn.example.com/v/1/index.m3u8',
        mediaId: 'drama-1',
        episode: 3,
      );
      final b = VideoPosterCache.keyFor(
        'https://cdn.example.com/v/1/index.m3u8',
        mediaId: 'drama-1',
        episode: 3,
      );
      final ep4 = VideoPosterCache.keyFor(
        'https://cdn.example.com/v/1/index.m3u8',
        mediaId: 'drama-1',
        episode: 4,
      );
      final other = VideoPosterCache.keyFor(
        'https://cdn.example.com/v/1/index.m3u8',
        mediaId: 'drama-2',
        episode: 3,
      );
      expect(a, b);
      expect(a.length, 32);
      expect(a, isNot(ep4));
      expect(a, isNot(other));
    });

    test('URL 归一化：fragment/大小写/本地代理端口不影响 key，query 保留', () {
      expect(
        VideoPosterCache.normalizeUrl('HTTPS://CDN.Example.COM/a/index.m3u8#t=1'),
        'https://cdn.example.com/a/index.m3u8',
      );
      expect(
        VideoPosterCache.keyFor('http://127.0.0.1:8123/proxy?u=abc'),
        VideoPosterCache.keyFor('http://127.0.0.1:9999/proxy?u=abc'),
      );
      expect(
        VideoPosterCache.keyFor('https://cdn.example.com/a/index.m3u8?tk=1'),
        isNot(
          VideoPosterCache.keyFor('https://cdn.example.com/a/index.m3u8?tk=2'),
        ),
      );
    });
  });

  group('VideoPosterCache 命中 / 未命中 / in-flight', () {
    test('内存命中立即返回，不触发 fetcher', () async {
      var calls = 0;
      final h = await _make(
        fetcher: (url, {required Duration timeout}) async {
          calls++;
          return _png;
        },
      );
      addTearDown(h.dispose);
      const url = 'https://cdn.example.com/ep1.m3u8';

      expect(h.cache.peek(url, mediaId: 'm', episode: 1), isNull);
      expect(await h.cache.get(url, mediaId: 'm', episode: 1), _png);
      expect(h.cache.peek(url, mediaId: 'm', episode: 1), _png);
      expect(await h.cache.get(url, mediaId: 'm', episode: 1), _png);
      expect(calls, 1);
    });

    test('磁盘命中跨实例复用，不重复解码', () async {
      var calls = 0;
      final h = await _make(
        fetcher: (url, {required Duration timeout}) async {
          calls++;
          return _png;
        },
      );
      addTearDown(h.dispose);
      const url = 'https://cdn.example.com/ep2.m3u8';

      expect(await h.cache.get(url, mediaId: 'm', episode: 2), _png);
      h.cache.dispose(); // 只清内存，保留磁盘

      final reopened = VideoPosterCache(
        directory: h.dir,
        posterUrlResolver: (_, {required Duration timeout}) async => null,
      );
      expect(reopened.peek(url, mediaId: 'm', episode: 2), isNull);
      expect(await reopened.get(url, mediaId: 'm', episode: 2), _png);
      expect(calls, 1);
      final files = Directory(
        '${h.dir.path}${Platform.pathSeparator}hg_video_posters',
      ).listSync().whereType<File>().toList();
      expect(files.length, 1);
    });

    test('并发相同 key 合并为一次解码', () async {
      final gate = Completer<void>();
      var calls = 0;
      final h = await _make(
        fetcher: (url, {required Duration timeout}) async {
          calls++;
          await gate.future;
          return _png;
        },
      );
      addTearDown(h.dispose);
      const url = 'https://cdn.example.com/ep3.m3u8';
      final f1 = h.cache.get(url, mediaId: 'm', episode: 3);
      final f2 = h.cache.get(url, mediaId: 'm', episode: 3);
      final f3 = h.cache.get(url, mediaId: 'm', episode: 3);
      gate.complete();
      final results = await Future.wait([f1, f2, f3]);
      expect(results, [_png, _png, _png]);
      expect(calls, 1);
    });
  });

  group('LRU 淘汰与过期清理', () {
    test('内存 LRU 超出上限时淘汰最久未用条目', () async {
      var counter = 0;
      final h = await _make(
        maxMemory: 2,
        fetcher: (url, {required Duration timeout}) async => _jpeg(++counter),
      );
      addTearDown(h.dispose);
      final c = h.cache;
      await c.get('https://cdn.example.com/a.m3u8');
      await c.get('https://cdn.example.com/b.m3u8');
      // 命中 a，使 b 成为最久未用
      expect(c.peek('https://cdn.example.com/a.m3u8'), isNotNull);
      await c.get('https://cdn.example.com/c.m3u8');
      expect(c.peek('https://cdn.example.com/a.m3u8'), isNotNull);
      expect(c.peek('https://cdn.example.com/b.m3u8'), isNull);
      expect(c.peek('https://cdn.example.com/c.m3u8'), isNotNull);
    });

    test('磁盘按容量与条数上限淘汰最旧文件', () async {
      var counter = 0;
      final h = await _make(
        maxDiskBytes: 2 * 68 + 10,
        maxDiskEntries: 5,
        fetcher: (url, {required Duration timeout}) async => _jpeg(++counter),
      );
      addTearDown(h.dispose);
      final c = h.cache;
      await c.get('https://cdn.example.com/d1.m3u8');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await c.get('https://cdn.example.com/d2.m3u8');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      // d1 再次命中刷新 LRU，磁盘上应淘汰 d2
      await c.get('https://cdn.example.com/d1.m3u8');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await c.get('https://cdn.example.com/d3.m3u8');

      final files = Directory(
        '${h.dir.path}${Platform.pathSeparator}hg_video_posters',
      ).listSync().whereType<File>().toList();
      expect(files.length, lessThanOrEqualTo(2));
      expect(await c.peekDiskByKey(VideoPosterCache.keyFor(
          'https://cdn.example.com/d1.m3u8')), isNotNull);
      expect(await c.peekDiskByKey(VideoPosterCache.keyFor(
          'https://cdn.example.com/d2.m3u8')), isNull);
    });

    test('过期磁盘条目被删除并重新获取', () async {
      var now = DateTime(2026, 1, 1);
      var calls = 0;
      final h = await _make(
        now: () => now,
        maxAge: const Duration(days: 1),
        fetcher: (url, {required Duration timeout}) async => _jpeg(++calls),
      );
      addTearDown(h.dispose);
      const url = 'https://cdn.example.com/old.m3u8';
      await h.cache.get(url);
      expect(calls, 1);
      h.cache.dispose();

      now = now.add(const Duration(days: 2));
      final reopened = VideoPosterCache(
        directory: h.dir,
        maxAge: const Duration(days: 1),
        posterUrlResolver: (_, {required Duration timeout}) async => null,
        fetcher: (u, {required Duration timeout}) async => _jpeg(++calls),
        now: () => now,
      );
      await reopened.get(url);
      expect(calls, 2);
    });
  });

  group('失败 / 超时兜底', () {
    test('fetcher 抛异常返回 null，不写磁盘', () async {
      final h = await _make(
        fetcher: (url, {required Duration timeout}) => throw const SocketException('offline'),
      );
      addTearDown(h.dispose);
      expect(
        await h.cache.get('https://cdn.example.com/fail.m3u8'),
        isNull,
      );
      expect(h.cache.peek('https://cdn.example.com/fail.m3u8'), isNull);
      final dir = Directory(
        '${h.dir.path}${Platform.pathSeparator}hg_video_posters',
      );
      expect(dir.existsSync() ? dir.listSync().length : 0, 0);
    });

    test('非法图片字节与超时均返回 null', () async {
      final invalid = await _make(
        fetcher: (url, {required Duration timeout}) async => Uint8List.fromList(List<int>.filled(64, 1)),
      );
      addTearDown(invalid.dispose);
      expect(await invalid.cache.get('https://cdn.example.com/invalid.m3u8'), isNull);

      final slow = await _make(
        fetcher: (url, {required Duration timeout}) async {
          await Future<void>.delayed(const Duration(seconds: 2));
          return _png;
        },
      );
      addTearDown(slow.dispose);
      expect(
        await slow.cache.get(
          'https://cdn.example.com/slow.m3u8',
          timeout: const Duration(milliseconds: 60),
        ),
        isNull,
      );
    });

    test('isValidImage 识别 JPEG/PNG/WebP 并拒绝坏数据', () {
      expect(VideoPosterCache.isValidImage(_png), isTrue);
      expect(VideoPosterCache.isValidImage(_jpeg()), isTrue);
      expect(
        VideoPosterCache.isValidImage(Uint8List.fromList([
          0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50,
          ...List<int>.filled(32, 0),
        ])),
        isTrue,
      );
      expect(VideoPosterCache.isValidImage(null), isFalse);
      expect(VideoPosterCache.isValidImage(Uint8List(0)), isFalse);
      expect(VideoPosterCache.isValidImage(Uint8List(64)), isFalse);
    });
  });

  group('VideoPoster widget', () {
    testWidgets('缓存未命中/失败时显示纯黑，不回退封面', (tester) async {
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('hg_poster_widget_'),
      ))!;
      final cache = VideoPosterCache(
        directory: dir,
        posterUrlResolver: (_, {required Duration timeout}) async => null,
        fetcher: (url, {required Duration timeout}) async => null,
        fetchTimeout: const Duration(milliseconds: 50),
      );
      addTearDown(() {
        cache.dispose();
        dir.deleteSync(recursive: true);
      });
      await tester.pumpWidget(
        VideoPoster(
          videoUrl: 'https://cdn.example.com/black.m3u8',
          cache: cache,
        ),
      );
      await tester.pumpAndSettle();
      final box = tester.widget<ColoredBox>(find.byType(ColoredBox));
      expect(box.color, const Color(0xFF000000));
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('内存命中时立即渲染 poster 图片', (tester) async {
      final dir = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('hg_poster_widget_'),
      ))!;
      final cache = VideoPosterCache(
        directory: dir,
        posterUrlResolver: (_, {required Duration timeout}) async => null,
        fetcher: (url, {required Duration timeout}) async => _png,
      );
      addTearDown(() {
        cache.dispose();
        dir.deleteSync(recursive: true);
      });
      const url = 'https://cdn.example.com/hit.m3u8';
      // testWidgets 的 FakeAsync 区域不驱动 dart:io 磁盘写入，
      // 预置缓存必须经 runAsync 执行，否则 _writeDisk 会一直挂起。
      await tester.runAsync(() => cache.get(url));
      Uint8List? rendered;
      await tester.pumpWidget(
        VideoPoster(
          videoUrl: url,
          cache: cache,
          imageBuilder: (bytes, fit, alignment) {
            rendered = bytes;
            return const SizedBox(key: ValueKey('poster_image'));
          },
        ),
      );
      expect(find.byKey(const ValueKey('poster_image')), findsOneWidget);
      expect(rendered, _png);
    });
  });
}

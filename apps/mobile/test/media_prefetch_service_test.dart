import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_mobile/src/services/media_prefetch_service.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

class _FakeRepo implements HuangguoRepository {
  _FakeRepo(this.playbackUrl, {this.urlFor});

  final String playbackUrl;
  final String Function(String id, int ep)? urlFor;
  int detailCalls = 0;
  int playbackCalls = 0;
  int commentCalls = 0;
  int authorCalls = 0;

  @override
  Future<VideoDetail> detail(String id) async {
    detailCalls++;
    return VideoDetail(
      id: id,
      title: '短剧$id',
      cover: '/cover/$id.jpg',
      like: 5,
      collect: 6,
      commentCount: 7,
      authorId: 7,
      authorName: '作者7',
      episodeCount: 2,
    );
  }

  @override
  Future<PlaybackInfo> playback(String id, int ep) async {
    playbackCalls++;
    return PlaybackInfo(url: urlFor?.call(id, ep) ?? playbackUrl);
  }

  @override
  Future<Paged<CommentItem>> comments(
    String videoId,
    int page, {
    int size = 20,
  }) async {
    commentCalls++;
    return Paged<CommentItem>(
      items: [CommentItem(id: 1, content: '评论')],
      page: page,
      pages: 1,
      total: 1,
    );
  }

  @override
  Future<AuthorProfile> author(String uid) async {
    authorCalls++;
    return AuthorProfile(id: int.parse(uid), avatar: '/avatar/$uid.png');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late HttpServer origin;
  late String originBase;
  late Map<String, int> hits;
  late Directory tempDir;
  late Duration originDelay;

  Future<void> handleOrigin(HttpRequest request) async {
    final path = request.uri.path;
    hits[path] = (hits[path] ?? 0) + 1;
    if (originDelay > Duration.zero) {
      await Future<void>.delayed(originDelay);
    }
    final response = request.response;
    if (path == '/master.m3u8') {
      response.headers.contentType = ContentType(
        'application',
        'vnd.apple.mpegurl',
      );
      response.write(
        '#EXTM3U\n'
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
      response.add([1, 2, 3, 4]);
    } else if (path.startsWith('/high/seg') && path.endsWith('.ts')) {
      response.add(List<int>.filled(48, 9));
    } else {
      response.statusCode = HttpStatus.notFound;
    }
    await response.close();
  }

  setUp(() async {
    hits = {};
    originDelay = Duration.zero;
    tempDir = await Directory.systemTemp.createTemp('hg_media_prefetch_test');
    origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    originBase = 'http://127.0.0.1:${origin.port}';
    origin.listen((request) {
      handleOrigin(request);
    });
  });

  tearDown(() async {
    await origin.close(force: true);
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  String resolveCover(String raw) =>
      raw.startsWith('http') ? raw : 'https://cover.test$raw';

  int originHits() => hits.values.fold(0, (a, b) => a + b);

  test('offline: metadata/cover prefetched but no media prefetch and playback stays direct', () async {
    final source = '$originBase/master.m3u8';
    final repo = _FakeRepo(source);
    final feed = FeedPrefetcher(repo);
    final warmed = <String>[];
    final service = MediaPrefetchService(
      feed: feed,
      networkChecker: () async => PrefetchNetwork.offline,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (url) async => warmed.add(url),
    );

    await service.prefetchVideo(
      videoId: 'v1',
      ep: 1,
      coverUrl: '/list/v1.jpg',
      resolveCover: resolveCover,
    );

    expect(repo.detailCalls, 1);
    expect(feed.cachedDetail('v1')?.like, 5);
    expect(feed.cachedComments('v1'), isNotNull);
    expect(warmed, contains('https://cover.test/list/v1.jpg'));
    expect(warmed, contains('https://cover.test/cover/v1.jpg'));
    expect(warmed, contains('https://cover.test/avatar/7.png'));
    expect(originHits(), 0, reason: '离线不应预取视频媒体');
    expect(await service.playbackUrl(source), source);
    await service.dispose();
  });

  test('cellular: priority 0/1 gets lightweight 2-segment preheat and proxy playback', () async {
    final source = '$originBase/master.m3u8';
    final repo = _FakeRepo(source);
    final feed = FeedPrefetcher(repo);
    final service = MediaPrefetchService(
      feed: feed,
      networkChecker: () async => PrefetchNetwork.cellular,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (_) async {},
    );

    await service.prefetchVideo(
      videoId: 'v1',
      ep: 1,
      coverUrl: '/list/v1.jpg',
      resolveCover: resolveCover,
      priority: 0,
    );

    expect(hits['/master.m3u8'], 1);
    expect(hits['/high/index.m3u8'], 1);
    expect(hits['/high/enc.key'], 1);
    expect(hits['/high/seg0.ts'], 1);
    expect(hits['/high/seg1.ts'], 1);
    expect(hits['/high/seg2.ts'], isNull, reason: '蜂窝下最多轻量预热 2 个分片');
    expect(await service.playbackUrl(source), startsWith('http://127.0.0.1:'));
    await service.dispose();
  });

  test('cellular: low-priority (>=2) task skips media preheat and stays direct', () async {
    final source = '$originBase/master.m3u8';
    final repo = _FakeRepo(source);
    final feed = FeedPrefetcher(repo);
    final service = MediaPrefetchService(
      feed: feed,
      networkChecker: () async => PrefetchNetwork.cellular,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (_) async {},
    );

    await service.prefetchVideo(videoId: 'v2', ep: 1, priority: 2);

    expect(originHits(), 0, reason: '蜂窝下低优先级任务不预热媒体');
    expect(await service.playbackUrl(source), source);
    await service.dispose();
  });

  test('PlaybackPrefetchPolicy resolves adaptive depth by network and priority', () {
    expect(
      PlaybackPrefetchPolicy.mediaSegments(
        network: PrefetchNetwork.wifi,
        priority: 2,
        requested: 99,
      ),
      PlaybackPrefetchPolicy.wifiMaxSegments,
    );
    expect(
      PlaybackPrefetchPolicy.mediaSegments(
        network: PrefetchNetwork.cellular,
        priority: 1,
        requested: 8,
      ),
      PlaybackPrefetchPolicy.cellularMaxSegments,
    );
    expect(
      PlaybackPrefetchPolicy.mediaSegments(
        network: PrefetchNetwork.cellular,
        priority: 2,
        requested: 8,
      ),
      0,
    );
    expect(
      PlaybackPrefetchPolicy.mediaSegments(
        network: PrefetchNetwork.offline,
        priority: 0,
        requested: 8,
      ),
      0,
    );
  });

  test('Wi-Fi: prefetches HLS manifest/key/segments and serves playback via local cache proxy', () async {
    final source = '$originBase/master.m3u8';
    final repo = _FakeRepo(source);
    final feed = FeedPrefetcher(repo);
    final service = MediaPrefetchService(
      feed: feed,
      wifiChecker: () async => true,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (_) async {},
    );

    await service.prefetchVideo(
      videoId: 'v1',
      ep: 1,
      coverUrl: '/list/v1.jpg',
      resolveCover: resolveCover,
      maxSegments: 2,
    );

    expect(hits['/master.m3u8'], 1);
    expect(hits['/high/index.m3u8'], 1);
    expect(hits['/high/enc.key'], 1);
    expect(hits['/high/seg0.ts'], 1);
    expect(hits['/high/seg1.ts'], 1);
    expect(hits['/high/seg2.ts'], isNull);

    final proxied = await service.playbackUrl(source);
    expect(proxied, startsWith('http://127.0.0.1:'));
    expect(proxied, contains('/hls?u='));
    // 同一地址重复解析复用同一代理地址
    expect(await service.playbackUrl(source), proxied);

    // 播放器请求代理清单：直接命中缓存，不再回源
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(proxied));
      final response = await request.close();
      expect(response.statusCode, HttpStatus.ok);
      final body = await response.transform(utf8.decoder).join();
      expect(body, contains('#EXT-X-STREAM-INF'));
      expect(hits['/master.m3u8'], 1);
    } finally {
      client.close(force: true);
    }
    await service.dispose();
  });

  test('duplicate prefetch requests are coalesced', () async {
    final source = '$originBase/master.m3u8';
    final repo = _FakeRepo(source);
    final feed = FeedPrefetcher(repo);
    final service = MediaPrefetchService(
      feed: feed,
      wifiChecker: () async => true,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (_) async {},
    );

    await Future.wait([
      service.prefetchVideo(videoId: 'v2', ep: 1, maxSegments: 1),
      service.prefetchVideo(videoId: 'v2', ep: 1, maxSegments: 1),
    ]);
    expect(hits['/master.m3u8'], 1);
    expect(hits['/high/seg0.ts'], 1);
    expect(repo.detailCalls, 1);
    await service.dispose();
  });

  test(
    'Wi-Fi cached proxy URL is not reused after switching to cellular',
    () async {
      final source = '$originBase/master.m3u8';
      final repo = _FakeRepo(source);
      final feed = FeedPrefetcher(repo);
      var wifi = true;
      final service = MediaPrefetchService(
        feed: feed,
        wifiChecker: () async => wifi,
        cacheDirProvider: () async => tempDir,
        coverWarmup: (_) async {},
      );

      final proxied = await service.playbackUrl(source);
      expect(proxied, startsWith('http://127.0.0.1:'));

      wifi = false;
      expect(
        await service.playbackUrl(source),
        source,
        reason: '切换移动网络后不能命中之前缓存的本地代理地址',
      );

      wifi = true;
      expect(
        await service.playbackUrl(source),
        startsWith('http://127.0.0.1:'),
      );
      await service.dispose();
    },
  );

  test(
    'new valid request supersedes canceled in-flight prefetch for same URL',
    () async {
      final source = '$originBase/master.m3u8';
      final repo = _FakeRepo(source);
      final feed = FeedPrefetcher(repo);
      originDelay = const Duration(milliseconds: 25);
      final service = MediaPrefetchService(
        feed: feed,
        wifiChecker: () async => true,
        cacheDirProvider: () async => tempDir,
        coverWarmup: (_) async {},
      );

      var oldAlive = true;
      final oldTask = service.prefetchVideo(
        videoId: 'v3',
        ep: 1,
        maxSegments: 2,
        shouldContinue: () => oldAlive,
      );
      await Future<void>.delayed(const Duration(milliseconds: 8));
      oldAlive = false;
      final newTask = service.prefetchVideo(
        videoId: 'v3',
        ep: 1,
        maxSegments: 2,
        shouldContinue: () => true,
      );
      await Future.wait([oldTask, newTask]);

      expect(hits['/master.m3u8'], 1);
      expect(hits['/high/index.m3u8'], 1);
      expect(hits['/high/enc.key'], 1);
      expect(hits['/high/seg0.ts'], 1);
      expect(hits['/high/seg1.ts'], 1);
      expect(hits['/high/seg2.ts'], isNull);
      await service.dispose();
    },
  );

  test('media queue drops lowest-priority task when full', () async {
    originDelay = const Duration(milliseconds: 40);
    final urls = {
      'a': '$originBase/a.m3u8',
      'b': '$originBase/b.m3u8',
      'c': '$originBase/c.m3u8',
      'd': '$originBase/d.m3u8',
    };
    final repo = _FakeRepo('', urlFor: (id, ep) => urls[id]!);
    final feed = FeedPrefetcher(repo);
    final service = MediaPrefetchService(
      feed: feed,
      wifiChecker: () async => true,
      cacheDirProvider: () async => tempDir,
      coverWarmup: (_) async {},
    );

    // a 先占住执行通道（慢响应）
    final futures = <Future<void>>[
      service.prefetchVideo(videoId: 'a', ep: 1, priority: 2),
    ];
    for (var i = 0; i < 100 && hits['/a.m3u8'] == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(hits['/a.m3u8'], 1);

    // 队列允许 2 个待处理：b/c 同为低优先级，d 为最高优先级
    futures.addAll([
      service.prefetchVideo(videoId: 'b', ep: 1, priority: 2),
      service.prefetchVideo(videoId: 'c', ep: 1, priority: 2),
      service.prefetchVideo(videoId: 'd', ep: 1, priority: 0),
    ]);
    await Future.wait(futures);

    // 更紧急的 d 与较早的 b 被保留处理，最不紧急的 c 被丢弃
    expect(hits['/d.m3u8'], 1);
    expect(hits['/b.m3u8'], 1);
    expect(hits['/c.m3u8'], isNull);
    await service.dispose();
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_desktop/src/features/player/playback_url_resolver.dart';

void main() {
  group('PlaybackUrlResolver', () {
    test('缓存命中不再重复取链，并应用本地代理映射', () async {
      var calls = 0;
      final resolver = PlaybackUrlResolver(
        loader: (id, ep) async {
          calls++;
          return 'https://cdn.test/$id/$ep.m3u8';
        },
        proxyMapper: (url) => 'http://127.0.0.1:1/hls?u=${Uri.encodeQueryComponent(url)}',
      );

      final a = await resolver.resolve('v1', 1);
      final b = await resolver.resolve('v1', 1);
      expect(a, b);
      expect(calls, 1);
      expect(
        a,
        'http://127.0.0.1:1/hls?u=https%3A%2F%2Fcdn.test%2Fv1%2F1.m3u8',
      );
      expect(resolver.peek('v1', 1), 'https://cdn.test/v1/1.m3u8');
    });

    test('同 key 并发请求合并为一次取链', () async {
      var calls = 0;
      final gate = Completer<String>();
      final resolver = PlaybackUrlResolver(
        loader: (id, ep) {
          calls++;
          return gate.future;
        },
      );
      final f1 = resolver.resolve('v1', 2);
      final f2 = resolver.resolve('v1', 2);
      gate.complete('https://cdn.test/v1/2.m3u8');
      expect(await f1, await f2);
      expect(calls, 1);
    });

    test('失败不写缓存，后续可重新取链', () async {
      var calls = 0;
      final resolver = PlaybackUrlResolver(
        loader: (id, ep) async {
          calls++;
          if (calls == 1) throw StateError('network down');
          return 'https://cdn.test/ok.m3u8';
        },
      );
      await expectLater(resolver.resolve('v1', 1), throwsStateError);
      expect(resolver.peek('v1', 1), isNull);
      expect(await resolver.resolve('v1', 1), 'https://cdn.test/ok.m3u8');
      expect(calls, 2);
    });

    test('空地址视为失败且不入缓存', () async {
      final resolver = PlaybackUrlResolver(loader: (_, __) async => '   ');
      await expectLater(resolver.resolve('v1', 1), throwsStateError);
      expect(resolver.peek('v1', 1), isNull);
    });

    test('超过 TTL 后重新取链', () async {
      var now = DateTime(2026, 1, 1);
      var calls = 0;
      final resolver = PlaybackUrlResolver(
        ttl: const Duration(minutes: 3),
        loader: (id, ep) async => 'https://cdn.test/${++calls}.m3u8',
        now: () => now,
      );
      final first = await resolver.resolve('v1', 1);
      now = now.add(const Duration(minutes: 2, seconds: 59));
      expect(await resolver.resolve('v1', 1), first);
      now = now.add(const Duration(seconds: 2));
      expect(await resolver.resolve('v1', 1), 'https://cdn.test/2.m3u8');
      expect(calls, 2);
    });

    test('LRU 超出容量淘汰最久未使用条目', () async {
      final resolver = PlaybackUrlResolver(
        maxEntries: 2,
        loader: (id, ep) async => 'https://cdn.test/$ep.m3u8',
      );
      await resolver.resolve('v1', 1);
      await resolver.resolve('v1', 2);
      expect(resolver.peek('v1', 1), isNotNull);
      await resolver.resolve('v1', 3);
      expect(resolver.peek('v1', 1), isNotNull);
      expect(resolver.peek('v1', 2), isNull);
    });

    test('强制刷新跳过缓存并通知上游失效与换源', () async {
      var calls = 0;
      var invalidated = 0;
      var refreshed = 0;
      final resolver = PlaybackUrlResolver(
        loader: (id, ep) async => 'https://cdn.test/${++calls}.m3u8',
        onInvalidate: (_, __) => invalidated++,
        onForceRefresh: () => refreshed++,
      );
      await resolver.resolve('v1', 1);
      final fresh = await resolver.resolve('v1', 1, forceRefresh: true);
      expect(fresh, 'https://cdn.test/2.m3u8');
      expect(invalidated, 1);
      expect(refreshed, 1);
      expect(await resolver.resolve('v1', 1), fresh);
    });

    test('prefetch 遵守 shouldContinue 且失败静默', () async {
      var calls = 0;
      final resolver = PlaybackUrlResolver(
        loader: (_, __) async {
          calls++;
          throw StateError('offline');
        },
      );
      await resolver.prefetch('v1', 1, shouldContinue: () => false);
      expect(calls, 0);
      await resolver.prefetch('v1', 1);
      expect(calls, 1);
      expect(resolver.peek('v1', 1), isNull);
    });
  });
}

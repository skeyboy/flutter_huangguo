import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../lib/src/features/player/episode_switch.dart';
import '../lib/src/services/episode_url_resolver.dart';
import '../lib/src/services/playback_metrics.dart';

void main() {
  group('PlaybackMetricsCollector', () {
    test('聚合起播/切集/命中率/缓冲占比/恢复动作，可重置', () {
      final m = PlaybackMetricsCollector(logInterval: Duration.zero)
        ..recordStartup(const Duration(milliseconds: 400), 'urlCacheHit')
        ..recordStartup(const Duration(milliseconds: 1200), 'urlCacheMiss')
        ..recordSwitch(const Duration(milliseconds: 300), 'sameSeries')
        ..recordUrlCache(true)
        ..recordUrlCache(true)
        ..recordUrlCache(false)
        ..recordBuffering(const Duration(milliseconds: 500), Duration.zero)
        ..recordBuffering(Duration.zero, const Duration(seconds: 4))
        ..recordRecovery('retrySameSource', 'transport');

      final s = m.snapshot();
      expect(s['urlCacheHitRate'], closeTo(0.667, 0.001));
      expect(s['urlCacheHits'], 2);
      expect(s['urlCacheMisses'], 1);
      expect((s['bufferingRatio'] as num), closeTo(0.125, 0.001));
      expect(s['recovery'], {'retrySameSource@transport': 1});
      final startup = s['startup'] as Map<String, dynamic>;
      final hit = startup['urlCacheHit'] as Map<String, dynamic>;
      expect(hit['n'], 1);
      expect(hit['p50Ms'], 400);
      final switchStats = s['switch'] as Map<String, dynamic>;
      final same = switchStats['sameSeries'] as Map<String, dynamic>;
      expect(same['p90Ms'], 300);
      expect(m.summaryLine(), contains('urlCacheHitRate'));

      m.reset();
      final empty = m.snapshot();
      expect(empty['urlCacheHits'], 0);
      expect((empty['startup'] as Map).isEmpty, isTrue);
      expect((empty['recovery'] as Map).isEmpty, isTrue);
    });
  });

  group('EpisodeUrlResolver', () {
    test('命中缓存不重复取链，并记录命中率', () async {
      var calls = 0;
      final metrics = PlaybackMetricsCollector(logInterval: Duration.zero);
      final resolver = EpisodeUrlResolver(
        loader: (id, ep) async {
          calls++;
          return 'https://cdn.test/$id/$ep.m3u8';
        },
        metrics: metrics,
        onInvalidate: (_, __) {},
      );
      final a = await resolver.resolve('v1', 1);
      final b = await resolver.resolve('v1', 1);
      expect(a, b);
      expect(calls, 1);
      expect(metrics.snapshot()['urlCacheHits'], 1);
      expect(metrics.snapshot()['urlCacheMisses'], 1);
    });

    test('同 key 并发请求合并为一次取链', () async {
      var calls = 0;
      final gate = Completer<String>();
      final resolver = EpisodeUrlResolver(
        loader: (id, ep) {
          calls++;
          return gate.future;
        },
        onInvalidate: (_, __) {},
      );
      final f1 = resolver.resolve('v1', 2);
      final f2 = resolver.resolve('v1', 2);
      gate.complete('https://cdn.test/v1/2.m3u8');
      expect(await f1, await f2);
      expect(calls, 1);
    });

    test('失败不写缓存，后续可重新取链', () async {
      var calls = 0;
      final resolver = EpisodeUrlResolver(
        loader: (id, ep) async {
          calls++;
          if (calls == 1) throw StateError('network down');
          return 'https://cdn.test/ok.m3u8';
        },
        onInvalidate: (_, __) {},
      );
      await expectLater(resolver.resolve('v1', 1), throwsStateError);
      expect(resolver.peek('v1', 1), isNull);
      expect(await resolver.resolve('v1', 1), 'https://cdn.test/ok.m3u8');
      expect(calls, 2);
    });

    test('空地址视为失败且不入缓存', () async {
      final resolver = EpisodeUrlResolver(
        loader: (_, __) async => '   ',
        onInvalidate: (_, __) {},
      );
      await expectLater(resolver.resolve('v1', 1), throwsStateError);
      expect(resolver.peek('v1', 1), isNull);
    });

    test('超过 TTL 后重新取链', () async {
      var now = DateTime(2026, 1, 1, 0, 0, 0);
      var calls = 0;
      final resolver = EpisodeUrlResolver(
        ttl: const Duration(minutes: 3),
        loader: (id, ep) async => 'https://cdn.test/${++calls}.m3u8',
        onInvalidate: (_, __) {},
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
      final resolver = EpisodeUrlResolver(
        maxEntries: 2,
        loader: (id, ep) async => 'https://cdn.test/$ep.m3u8',
        onInvalidate: (_, __) {},
      );
      await resolver.resolve('v1', 1);
      await resolver.resolve('v1', 2);
      // 访问 1 刷新其活跃度，随后写入 3 应淘汰 2
      expect(resolver.peek('v1', 1), isNotNull);
      await resolver.resolve('v1', 3);
      expect(resolver.peek('v1', 1), isNotNull);
      expect(resolver.peek('v1', 2), isNull);
      expect(resolver.peek('v1', 3), isNotNull);
    });

    test('强制刷新跳过缓存并通知上游失效', () async {
      var calls = 0;
      final invalidated = <String>[];
      final resolver = EpisodeUrlResolver(
        loader: (id, ep) async => 'https://cdn.test/${++calls}.m3u8',
        onInvalidate: (id, ep) => invalidated.add(EpisodeUrlResolver.keyOf(id, ep)),
      );
      await resolver.resolve('v1', 1);
      final fresh = await resolver.resolve('v1', 1, forceRefresh: true);
      expect(fresh, 'https://cdn.test/2.m3u8');
      expect(invalidated, [EpisodeUrlResolver.keyOf('v1', 1)]);
      // 新地址已写回缓存
      expect(await resolver.resolve('v1', 1), fresh);
    });

    test('prefetch 遵守 shouldContinue 且失败静默', () async {
      var calls = 0;
      final resolver = EpisodeUrlResolver(
        loader: (_, __) async {
          calls++;
          throw StateError('offline');
        },
        onInvalidate: (_, __) {},
      );
      await resolver.prefetch('v1', 1, shouldContinue: () => false);
      expect(calls, 0);
      await resolver.prefetch('v1', 1);
      expect(calls, 1);
      expect(resolver.peek('v1', 1), isNull);
    });

    test('同剧切集上下文枚举名称与指标分桶一致', () {
      expect(EpisodeSwitchKind.sameSeries.name, 'sameSeries');
      expect(EpisodeSwitchKind.crossSeries.name, 'crossSeries');
    });
  });
}

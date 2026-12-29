import 'package:flutter_test/flutter_test.dart';
import 'package:hg_mobile/src/services/playback_metrics.dart';

void main() {
  test('recordMediaPrefetch aggregates cache hit rate and bytes', () {
    final m = PlaybackMetricsCollector(logInterval: Duration.zero);
    m.recordMediaPrefetch(attempted: 4, cacheHits: 1, bytesFetched: 1024);
    m.recordMediaPrefetch(attempted: 4, cacheHits: 3, bytesFetched: 0);

    final prefetch = m.snapshot()['mediaPrefetch'] as Map<String, dynamic>;
    expect(prefetch['segments'], 8);
    expect(prefetch['cacheHits'], 4);
    expect(prefetch['cacheHitRate'], 0.5);
    expect(prefetch['bytesFetched'], 1024);

    m.reset();
    final cleared = m.snapshot()['mediaPrefetch'] as Map<String, dynamic>;
    expect(cleared['segments'], 0);
    expect(cleared['cacheHitRate'], 0.0);
  });
}

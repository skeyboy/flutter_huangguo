import 'package:flutter_test/flutter_test.dart';
import '../lib/src/features/player/player_slot_bench_stats.dart';

void main() {
  group('BenchSummary', () {
    test('computes min/mean/p50/p90/max with linear interpolation', () {
      final s = BenchSummary.fromMs([100, 200, 300, 400, 500]);
      expect(s.count, 5);
      expect(s.min, 100);
      expect(s.mean, 300);
      expect(s.p50, 300);
      expect(s.p90, 460);
      expect(s.max, 500);
    });

    test('handles single sample', () {
      final s = BenchSummary.fromMs([123.4]);
      expect(s.count, 1);
      expect(s.p50, 123.4);
      expect(s.p90, 123.4);
    });

    test('ignores non-finite values and empty list', () {
      final s = BenchSummary.fromMs([double.nan, 50, double.infinity, 150]);
      expect(s.count, 2);
      expect(s.mean, 100);
      final empty = BenchSummary.fromMs(const []);
      expect(empty.count, 0);
      expect(empty.mean, 0);
    });

    test('serializes rounded summary', () {
      final s = BenchSummary.fromMs([10.04, 20.06]);
      final json = s.toJson();
      expect(json['n'], 2);
      expect(json['meanMs'], 15.1);
      expect(json['minMs'], 10.0);
    });
  });

  group('BenchSample', () {
    test('toJson keeps optional milestones only when present', () {
      const sample = BenchSample(
        scenario: 'single',
        trial: 2,
        episode: 3,
        readyMs: 612.34,
        openDoneMs: 120.0,
        positionMs: 480.5,
        detector: 'signals',
      );
      final json = sample.toJson();
      expect(json['scenario'], 'single');
      expect(json['readyMs'], 612.3);
      expect(json['openDoneMs'], 120.0);
      expect(json['positionMs'], 480.5);
      expect(json.containsKey('preloadMs'), isFalse);
      expect(json['timedOut'], isFalse);
      expect(json['detector'], 'signals');
    });

    test('dual sample carries preload metric', () {
      const sample = BenchSample(
        scenario: 'dual',
        trial: 0,
        episode: 2,
        readyMs: 16.7,
        preloadMs: 890.2,
        detector: 'signals',
      );
      final json = sample.toJson();
      expect(json['preloadMs'], 890.2);
      expect(json['readyMs'], 16.7);
    });
  });
}

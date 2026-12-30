import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_player/hg_player.dart';

void main() {
  group('classifyPlaybackError', () {
    test('401/403 与 AuthFailure → resetIdentity', () {
      final errors = <Object>[
        const AuthFailure('expired'),
        const NetworkFailure('unauthorized', statusCode: 401),
        const NetworkFailure('forbidden', statusCode: 403),
        Exception('Failed to open media: HTTP 403 Forbidden'),
      ];
      for (final error in errors) {
        final plan = classifyPlaybackError(error);
        expect(plan.primary, RecoveryAction.resetIdentity, reason: '$error');
        expect(plan.secondary, RecoveryAction.switchSource);
        expect(plan.category, 'identity');
        expect(plan.actionable, isTrue);
        expect(isRetryablePlaybackError(error), isFalse);
      }
    });

    test('404/410 → nextEpisode（内容不可恢复）', () {
      for (final code in [404, 410]) {
        final plan = classifyPlaybackError(
          NetworkFailure('gone', statusCode: code),
        );
        expect(plan.primary, RecoveryAction.nextEpisode);
        expect(plan.secondary, RecoveryAction.exit);
        expect(plan.category, 'content');
        expect(plan.automatic, isFalse);
        expect(plan.actionable, isFalse);
        expect(
          isRetryablePlaybackError(Exception('HTTP $code Not Found')),
          isFalse,
        );
      }
    });

    test('400 与解码错误 → switchSource', () {
      final badRequest = classifyPlaybackError(
        const NetworkFailure('bad request', statusCode: 400),
      );
      expect(badRequest.primary, RecoveryAction.switchSource);
      expect(badRequest.secondary, RecoveryAction.nextEpisode);
      expect(badRequest.category, 'source');
      expect(isRetryablePlaybackError(Exception('HTTP 400 Bad Request')), isFalse);

      for (final text in [
        'Decoder failed: unsupported codec hevc',
        'no video stream found',
        'bytevc2 format error',
      ]) {
        final plan = classifyPlaybackError(Exception(text));
        expect(plan.primary, RecoveryAction.switchSource, reason: text);
        expect(plan.category, 'decode', reason: text);
        expect(isRetryablePlaybackError(Exception(text)), isFalse);
      }
    });

    test('5xx 与超时 → retrySameSource 并自动退避', () {
      for (final code in [500, 502, 503, 504]) {
        final plan = classifyPlaybackError(
          NetworkFailure('server error', statusCode: code),
        );
        expect(plan.primary, RecoveryAction.retrySameSource, reason: '$code');
        expect(plan.secondary, RecoveryAction.switchSource);
        expect(plan.automatic, isTrue);
        expect(plan.backoff, const Duration(seconds: 1));
        expect(plan.category, 'transport');
        expect(isRetryablePlaybackError(Exception('HTTP $code')), isTrue);
      }

      final timeout = classifyPlaybackError(TimeoutException('timeout'));
      expect(timeout.primary, RecoveryAction.retrySameSource);
      expect(timeout.automatic, isTrue);
      expect(timeout.backoff, isNotNull);
      expect(isRetryablePlaybackError(timeout), isTrue);
      expect(
        isRetryablePlaybackError(Exception('connection reset by peer')),
        isTrue,
      );
    });
  });

  group('RecoveryBackoff', () {
    test('指数退避 + 0..249ms 抖动范围，达到 maxAttempts 返回 null', () {
      for (final jitterMs in [0, 249]) {
        var now = DateTime(2026, 1, 1);
        final backoff = RecoveryBackoff(
          base: const Duration(seconds: 1),
          maxAttempts: 3,
          circuitThreshold: 10,
          random: _FixedRandom(jitterMs),
          now: () => now,
        );
        final jitter = Duration(milliseconds: jitterMs);
        expect(backoff.nextDelay(), const Duration(seconds: 1) + jitter);
        expect(backoff.nextDelay(), const Duration(seconds: 2) + jitter);
        expect(backoff.nextDelay(), const Duration(seconds: 4) + jitter);
        expect(backoff.nextDelay(), isNull);
        now = now.add(const Duration(seconds: 1));
      }
    });

    test('同一线路 60s 内 3 次失败即熔断，且线路之间隔离', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        maxAttempts: 10,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _FixedRandom(0),
        now: () => now,
      );
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 2));
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull);
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      expect(backoff.isCircuitOpen('lineB'), isFalse);
      expect(backoff.nextDelay('lineA'), isNull);
      expect(backoff.nextDelay('lineB'), const Duration(seconds: 1));
    });

    test('recordSuccess 清零尝试次数、失败记录与熔断状态', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        maxAttempts: 2,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _FixedRandom(0),
        now: () => now,
      );
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 2));
      expect(backoff.nextDelay('lineA'), isNull); // 达到 maxAttempts

      backoff.recordSuccess('lineA');
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 2));
    });

    test('窗口到期后半开仅放行一次探测，失败按 2/4/8 倍延长窗口', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        base: const Duration(seconds: 1),
        maxAttempts: 10,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _FixedRandom(0),
        now: () => now,
      );
      backoff.nextDelay('lineA');
      now = now.add(const Duration(seconds: 1));
      backoff.nextDelay('lineA');
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // t=2s 熔断至 t=62s
      expect(backoff.isCircuitOpen('lineA'), isTrue);

      now = now.add(const Duration(seconds: 59)); // t=61s 仍在窗口内
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 1)); // t=62s 半开
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // 探测失败 → 延长 2 倍至 t=182s
      expect(backoff.isCircuitOpen('lineA'), isTrue);

      now = now.add(const Duration(seconds: 119)); // t=181s
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 1)); // t=182s 再次半开
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // 再次失败 → 延长 4 倍至 t=422s
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 239));
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 1)); // t=422s 第三次半开
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // 第三次失败 → 8 倍封顶
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 480));
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1));
    });

    test('半开探测成功后 recordSuccess 清零并恢复自动重试', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        base: const Duration(seconds: 1),
        maxAttempts: 10,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _FixedRandom(100),
        now: () => now,
      );
      backoff.nextDelay('lineA');
      now = now.add(const Duration(seconds: 1));
      backoff.nextDelay('lineA');
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull);

      now = now.add(const Duration(seconds: 60));
      expect(
        backoff.nextDelay('lineA'),
        const Duration(milliseconds: 1100),
      ); // base + 100ms 抖动
      backoff.recordSuccess('lineA');
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(
        backoff.nextDelay('lineA'),
        const Duration(milliseconds: 1100),
      );
    });
  });
}

/// 固定返回指定抖动值的 Random，便于精确断言退避窗口。
class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => value % max;
}

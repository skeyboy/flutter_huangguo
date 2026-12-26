import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';

import '../lib/src/features/player/episode_switch.dart';
import '../lib/src/features/player/player_error.dart';
import '../lib/src/services/playback_metrics.dart';

void main() {
  group('isRetryablePlaybackError', () {
    test('明确 4xx 资源/鉴权失败不可重试', () {
      expect(
        isRetryablePlaybackError(
            const NetworkFailure('inner 403', statusCode: 403)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(
            const NetworkFailure('not found', statusCode: 404)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(
            const NetworkFailure('content gone', statusCode: 410)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(
            const AuthFailure('登录已失效', statusCode: 401)),
        isFalse,
      );
    });

    test('播放器/网络库文本中的 HTTP 4xx 不可重试', () {
      expect(
        isRetryablePlaybackError(
            Exception('Failed to open media: HTTP 403 Forbidden')),
        isFalse,
      );
      expect(
        isRetryablePlaybackError('DioException: status code 404'),
        isFalse,
      );
    });

    test('超时、5xx、空地址与普通异常可重试', () {
      expect(isRetryablePlaybackError(TimeoutException('timeout')), isTrue);
      expect(
        isRetryablePlaybackError(
            const NetworkFailure('bad gateway', statusCode: 502)),
        isTrue,
      );
      expect(
          isRetryablePlaybackError(StateError('Playback url is empty')), isTrue);
      expect(isRetryablePlaybackError(Exception('connection reset')), isTrue);
      expect(isRetryablePlaybackError(Exception('error code 1234567')), isTrue);
    });
  });

  group('classifyPlaybackError', () {
    test('鉴权失败 → 重置身份，线路可作次选', () {
      final p = classifyPlaybackError(const AuthFailure('expired'));
      expect(p.primary, RecoveryAction.resetIdentity);
      expect(p.secondary, RecoveryAction.switchSource);
      expect(p.category, 'identity');
      expect(p.automatic, isFalse);
    });

    test('404/410 → 切下一集/退出，不自动重试', () {
      for (final code in [404, 410]) {
        final p = classifyPlaybackError(
            NetworkFailure('gone', statusCode: code));
        expect(p.primary, RecoveryAction.nextEpisode);
        expect(p.secondary, RecoveryAction.exit);
        expect(p.automatic, isFalse);
        expect(p.actionable, isFalse);
        expect(p.category, 'content');
      }
    });

    test('401/403 → 重置身份', () {
      final p = classifyPlaybackError(
          Exception('Failed to open media: HTTP 403 Forbidden'));
      expect(p.primary, RecoveryAction.resetIdentity);
      expect(p.category, 'identity');
    });

    test('400 → 切换线路', () {
      final p = classifyPlaybackError(const NetworkFailure('bad', statusCode: 400));
      expect(p.primary, RecoveryAction.switchSource);
      expect(p.secondary, RecoveryAction.nextEpisode);
      expect(p.category, 'source');
    });

    test('解码/编码不兼容 → 切换线路', () {
      final p = classifyPlaybackError(
          Exception('Decoder failed: unsupported codec hevc'));
      expect(p.primary, RecoveryAction.switchSource);
      expect(p.category, 'decode');
    });

    test('5xx 与超时 → 自动同源重试并退避', () {
      final server = classifyPlaybackError(
          const NetworkFailure('bad gateway', statusCode: 502));
      expect(server.primary, RecoveryAction.retrySameSource);
      expect(server.secondary, RecoveryAction.switchSource);
      expect(server.automatic, isTrue);
      expect(server.backoff, isNotNull);
      expect(server.category, 'transport');

      final timeout = classifyPlaybackError(TimeoutException('timeout'));
      expect(timeout.primary, RecoveryAction.retrySameSource);
      expect(timeout.automatic, isTrue);
    });

    test('未知错误保守同源重试', () {
      final p = classifyPlaybackError(Exception('mystery'));
      expect(p.primary, RecoveryAction.retrySameSource);
      expect(p.automatic, isFalse);
      expect(p.category, 'unknown');
    });
  });

  group('RecoveryBackoff', () {
    test('指数退避 + 抖动，达到上限后返回 null', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        base: const Duration(seconds: 1),
        maxAttempts: 3,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 10,
        random: _ZeroRandom(),
        now: () => now,
      );
      expect(backoff.nextDelay(), const Duration(seconds: 1));
      expect(backoff.nextDelay(), const Duration(seconds: 2));
      expect(backoff.nextDelay(), const Duration(seconds: 4));
      expect(backoff.nextDelay(), isNull);
      now = now.add(const Duration(seconds: 1));
    });

    test('同一线路 60s 内连续失败 3 次即熔断，窗口结束自动解除', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        maxAttempts: 10,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _ZeroRandom(),
        now: () => now,
      );
      expect(backoff.nextDelay('lineA'), isNotNull); // 第 1 次失败
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNotNull); // 第 2 次失败
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // 第 3 次失败 → 熔断
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      expect(backoff.isCircuitOpen('lineB'), isFalse);
      expect(backoff.nextDelay('lineA'), isNull);

      now = now.add(const Duration(seconds: 61));
      expect(backoff.isCircuitOpen('lineA'), isFalse);
    });

    test('熔断窗口结束后半开：仅放行一次探测，失败延长窗口，成功清零', () {
      var now = DateTime(2026, 1, 1);
      final backoff = RecoveryBackoff(
        maxAttempts: 10,
        circuitWindow: const Duration(seconds: 60),
        circuitThreshold: 3,
        random: _ZeroRandom(),
        now: () => now,
      );
      expect(backoff.nextDelay('lineA'), isNotNull); // 第 1 次失败
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNotNull); // 第 2 次失败
      now = now.add(const Duration(seconds: 1));
      expect(backoff.nextDelay('lineA'), isNull); // 第 3 次失败 → 熔断
      expect(backoff.isCircuitOpen('lineA'), isTrue);

      now = now.add(const Duration(seconds: 61));
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1)); // 半开放行探测
      expect(backoff.nextDelay('lineA'), isNull); // 探测失败 → 重新熔断 120s
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 119));
      expect(backoff.isCircuitOpen('lineA'), isTrue);
      now = now.add(const Duration(seconds: 2));
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(backoff.nextDelay('lineA'), const Duration(seconds: 1)); // 再次放行探测
      backoff.recordSuccess('lineA'); // 探测成功
      expect(backoff.isCircuitOpen('lineA'), isFalse);
      expect(backoff.nextDelay('lineA'), isNotNull); // 恢复正常自动重试
    });

    test('成功后清零尝试与失败记录', () {
      final backoff = RecoveryBackoff(
        maxAttempts: 2,
        circuitThreshold: 2,
        random: _ZeroRandom(),
      );
      expect(backoff.nextDelay('lineA'), isNotNull);
      backoff.recordSuccess('lineA');
      expect(backoff.nextDelay('lineA'), isNotNull);
      expect(backoff.nextDelay('lineA'), isNull);
    });
  });

  group('shouldHoldPreviousFrame', () {
    test('连续快速切集：新一轮已清零纹理标记但保持态仍有效时继续保留旧帧', () {
      expect(
        shouldHoldPreviousFrame(
          keepPreviousFrame: true,
          videoReady: false,
          textureFrameReady: false,
          alreadyHolding: true,
          hasError: false,
        ),
        isTrue,
      );
    });

    test('首切需画面已就绪；跨剧/失败不保留旧帧', () {
      expect(
        shouldHoldPreviousFrame(
          keepPreviousFrame: true,
          videoReady: true,
          textureFrameReady: true,
          alreadyHolding: false,
          hasError: false,
        ),
        isTrue,
      );
      expect(
        shouldHoldPreviousFrame(
          keepPreviousFrame: true,
          videoReady: false,
          textureFrameReady: true,
          alreadyHolding: false,
          hasError: false,
        ),
        isFalse,
      );
      expect(
        shouldHoldPreviousFrame(
          keepPreviousFrame: false,
          videoReady: true,
          textureFrameReady: true,
          alreadyHolding: true,
          hasError: false,
        ),
        isFalse,
      );
      expect(
        shouldHoldPreviousFrame(
          keepPreviousFrame: true,
          videoReady: true,
          textureFrameReady: true,
          alreadyHolding: true,
          hasError: true,
        ),
        isFalse,
      );
    });
  });

  group('PlaybackMetricsCollector 自动重试指标', () {
    test('记录自动重试次数与恢复率', () {
      final m = PlaybackMetricsCollector(logInterval: Duration.zero);
      m.recordAutoRetry();
      m.recordAutoRetry();
      m.recordAutoRetryRecovered();
      final auto = m.snapshot()['autoRetry'] as Map<String, dynamic>;
      expect(auto['attempts'], 2);
      expect(auto['recovered'], 1);
      expect(auto['recoveryRate'], 0.5);
    });
  });

  group('decideEpisodeSwitch', () {
    test('同作品为 sameSeries 并保留旧帧', () {
      final ctx = decideEpisodeSwitch(
        currentVideoId: 'v1',
        nextVideoId: 'v1',
        now: DateTime(2026, 1, 1, 12),
      );
      expect(ctx.kind, EpisodeSwitchKind.sameSeries);
      expect(ctx.keepPreviousFrame, isTrue);
      expect(ctx.startedAt, DateTime(2026, 1, 1, 12));
      expect(ctx.holdTimeout, const Duration(seconds: 10));
    });

    test('不同作品/冷启动为 crossSeries 不保留旧帧', () {
      final ctx = decideEpisodeSwitch(currentVideoId: 'v1', nextVideoId: 'v2');
      expect(ctx.kind, EpisodeSwitchKind.crossSeries);
      expect(ctx.keepPreviousFrame, isFalse);
      expect(EpisodeSwitchContext.coldStart.keepPreviousFrame, isFalse);
      expect(EpisodeSwitchContext.coldStart.startedAt, isNull);
    });
  });
}

/// 固定返回 0 抖动，便于断言退避时长。
class _ZeroRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;
}

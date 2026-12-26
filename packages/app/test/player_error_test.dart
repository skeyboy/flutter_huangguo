import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';

import '../lib/src/features/player/player_error.dart';

void main() {
  group('isRetryablePlaybackError', () {
    test('明确 4xx 资源/鉴权失败不可重试', () {
      expect(
        isRetryablePlaybackError(const NetworkFailure('inner 403', statusCode: 403)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(const NetworkFailure('not found', statusCode: 404)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(const NetworkFailure('content gone', statusCode: 410)),
        isFalse,
      );
      expect(
        isRetryablePlaybackError(const AuthFailure('登录已失效', statusCode: 401)),
        isFalse,
      );
    });

    test('播放器/网络库文本中的 HTTP 4xx 不可重试', () {
      expect(
        isRetryablePlaybackError(Exception('Failed to open media: HTTP 403 Forbidden')),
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
        isRetryablePlaybackError(NetworkFailure('bad gateway', statusCode: 502)),
        isTrue,
      );
      expect(isRetryablePlaybackError(StateError('Playback url is empty')), isTrue);
      expect(isRetryablePlaybackError(Exception('connection reset')), isTrue);
      expect(isRetryablePlaybackError(Exception('error code 1234567')), isTrue);
    });
  });
}

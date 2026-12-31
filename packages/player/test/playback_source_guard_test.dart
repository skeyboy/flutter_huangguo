import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/src/playback_source_guard.dart';

void main() {
  const url = 'https://cdn.example.com/ep1.m3u8';
  const other = 'https://cdn.example.com/ep2.m3u8';

  group('shouldReuseOpenedSource', () {
    test('同 URL 且未指定 startAt 时复用', () {
      expect(
        shouldReuseOpenedSource(currentUrl: url, incomingUrl: url),
        isTrue,
      );
    });

    test('同 URL 且 startAt 与当前位置差在 3 秒内复用（含边界）', () {
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          startAt: const Duration(seconds: 12),
          currentPosition: const Duration(seconds: 10),
        ),
        isTrue,
      );
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          startAt: const Duration(seconds: 7),
          currentPosition: const Duration(seconds: 10),
        ),
        isTrue,
      );
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          startAt: const Duration(seconds: 13),
          currentPosition: const Duration(seconds: 10),
        ),
        isTrue,
      );
    });

    test('startAt 超出 3 秒容差时不复用', () {
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          startAt: const Duration(milliseconds: 13001),
          currentPosition: const Duration(seconds: 10),
        ),
        isFalse,
      );
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          startAt: const Duration(milliseconds: 6999),
          currentPosition: const Duration(seconds: 10),
        ),
        isFalse,
      );
    });

    test('不同 URL 必须重新 open', () {
      expect(
        shouldReuseOpenedSource(currentUrl: url, incomingUrl: other),
        isFalse,
      );
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: other,
          startAt: const Duration(seconds: 1),
          currentPosition: const Duration(seconds: 1),
        ),
        isFalse,
      );
    });

    test('出错时即使同 URL 也必须重新 open', () {
      expect(
        shouldReuseOpenedSource(
          currentUrl: url,
          incomingUrl: url,
          hasError: true,
        ),
        isFalse,
      );
    });

    test('空 URL 不视为已打开源', () {
      expect(
        shouldReuseOpenedSource(currentUrl: '', incomingUrl: ''),
        isFalse,
      );
    });
  });
}

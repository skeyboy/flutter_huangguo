import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/player/early_recommendation.dart';

bool _decide({
  Duration duration = const Duration(seconds: 60),
  Duration position = const Duration(seconds: 51),
  int leadSeconds = 10,
  bool enabled = true,
  bool ready = true,
  bool loading = false,
  bool error = false,
  bool completed = false,
  bool pipActive = false,
  bool triggered = false,
}) =>
    shouldShowEarlyRecommendation(
      duration: duration,
      position: position,
      leadSeconds: leadSeconds,
      enabled: enabled,
      ready: ready,
      loading: loading,
      error: error,
      completed: completed,
      pipActive: pipActive,
      triggered: triggered,
    );

void main() {
  group('提前推荐小窗触发判定', () {
    test('默认提前 10 秒进入窗口时触发', () {
      expect(
        _decide(duration: const Duration(seconds: 60), position: const Duration(seconds: 50)),
        isTrue,
      );
      expect(
        _decide(duration: const Duration(seconds: 60), position: const Duration(seconds: 49)),
        isFalse,
      );
      expect(
        _decide(duration: const Duration(seconds: 60), position: const Duration(seconds: 60)),
        isFalse,
      );
    });

    test('可配置的提前秒数生效', () {
      expect(
        _decide(leadSeconds: 20, position: const Duration(seconds: 41)),
        isTrue,
      );
      expect(
        _decide(leadSeconds: 20, position: const Duration(seconds: 39)),
        isFalse,
      );
      expect(
        _decide(leadSeconds: 5, position: const Duration(seconds: 41)),
        isFalse,
      );
    });

    test('关闭开关、未就绪、加载/错误/完结/PiP/已触发均不弹', () {
      expect(_decide(enabled: false), isFalse);
      expect(_decide(ready: false), isFalse);
      expect(_decide(loading: true), isFalse);
      expect(_decide(error: true), isFalse);
      expect(_decide(completed: true), isFalse);
      expect(_decide(pipActive: true), isFalse);
      expect(_decide(triggered: true), isFalse);
    });

    test('过短视频不弹，避免刚起播遮挡', () {
      expect(
        _decide(
          duration: const Duration(seconds: 12),
          position: const Duration(seconds: 4),
        ),
        isFalse,
      );
    });

    test('用户回拖离开窗口后重置触发标记', () {
      expect(
        shouldResetEarlyRecommendation(
          duration: const Duration(seconds: 60),
          position: const Duration(seconds: 44),
          leadSeconds: 10,
          visible: true,
        ),
        isTrue,
      );
      expect(
        shouldResetEarlyRecommendation(
          duration: const Duration(seconds: 60),
          position: const Duration(seconds: 51),
          leadSeconds: 10,
          visible: true,
        ),
        isFalse,
      );
      expect(
        shouldResetEarlyRecommendation(
          duration: const Duration(seconds: 60),
          position: const Duration(seconds: 44),
          leadSeconds: 10,
          visible: false,
        ),
        isFalse,
      );
    });
  });

  group('播放提示与退出提示偏好', () {
    test('默认值与持久化', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = TokenStore(const FlutterSecureStorage(), prefs);

      expect(store.exitHintSuppressed, isFalse);
      expect(store.endRecommendHint, isTrue);
      expect(store.endRecommendLeadSeconds, 10);

      await store.setExitHintSuppressed(true);
      await store.setEndRecommendHint(false);
      await store.setEndRecommendLeadSeconds(20);

      expect(store.exitHintSuppressed, isTrue);
      expect(store.endRecommendHint, isFalse);
      expect(store.endRecommendLeadSeconds, 20);
    });

    test('提前秒数限制在合法范围', () async {
      SharedPreferences.setMockInitialValues({
        'hg_end_recommend_lead_seconds': 999,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = TokenStore(const FlutterSecureStorage(), prefs);
      expect(store.endRecommendLeadSeconds, 10);

      await store.setEndRecommendLeadSeconds(1);
      expect(store.endRecommendLeadSeconds, 5);
      await store.setEndRecommendLeadSeconds(120);
      expect(store.endRecommendLeadSeconds, 60);
    });
  });
}

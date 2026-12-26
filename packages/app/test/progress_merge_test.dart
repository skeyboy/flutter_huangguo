import 'package:flutter_test/flutter_test.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

EpisodeProgress _p(
  int ep,
  int ms, {
  String videoId = 'v1',
  DateTime? at,
  bool placeholder = false,
  bool reset = false,
}) =>
    EpisodeProgress(
      videoId: videoId,
      episode: ep,
      position: Duration(milliseconds: ms),
      updatedAt: at,
      placeholder: placeholder,
      reset: reset,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('mergeEpisodeProgress', () {
    test('同集取更大的位置，乱序到达不回退', () {
      final merged =
          mergeEpisodeProgress(_p(1, 120000), _p(1, 30000));
      expect(merged.positionMs, 120000);
      final forward =
          mergeEpisodeProgress(_p(1, 30000), _p(1, 120000));
      expect(forward.positionMs, 120000);
    });

    test('起播 0 占位不覆盖已有真实进度', () {
      final merged = mergeEpisodeProgress(
        _p(1, 90000),
        _p(1, 0, placeholder: true),
      );
      expect(merged.positionMs, 90000);
      expect(merged.placeholder, isFalse);
    });

    test('占位记录遇到真实进度让位', () {
      final merged = mergeEpisodeProgress(
        _p(1, 0, placeholder: true),
        _p(1, 15000),
      );
      expect(merged.positionMs, 15000);
      expect(merged.placeholder, isFalse);
    });

    test('reset 允许覆盖更大的旧进度并清除标记', () {
      final merged = mergeEpisodeProgress(
        _p(1, 200000),
        _p(1, 5000, reset: true),
      );
      expect(merged.positionMs, 5000);
      expect(merged.reset, isFalse);
    });

    test('跨集/跨作品各自独立，直接采用 incoming', () {
      final otherEp = mergeEpisodeProgress(_p(1, 200000), _p(2, 5000));
      expect(otherEp.episode, 2);
      expect(otherEp.positionMs, 5000);
      final otherVideo = mergeEpisodeProgress(
        _p(1, 200000),
        _p(1, 8000, videoId: 'v2'),
      );
      expect(otherVideo.videoId, 'v2');
      expect(otherVideo.positionMs, 8000);
    });
  });

  group('shouldResetProgress 回拖重置阈值', () {
    const dur = Duration(seconds: 139);

    test('回看 30 秒不触发重置', () {
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 100),
          next: const Duration(seconds: 70),
          duration: dur,
        ),
        isFalse,
      );
    });

    test('回看 70% 触发重置', () {
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 135),
          next: const Duration(seconds: 38),
          duration: dur,
        ),
        isTrue,
      );
    });

    test('回到开头 5% 内触发重置（从头播放）', () {
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 60),
          next: const Duration(seconds: 5),
          duration: dur,
        ),
        isTrue,
      );
    });

    test('前进或持平不触发重置', () {
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 60),
          next: const Duration(seconds: 70),
          duration: dur,
        ),
        isFalse,
      );
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 60),
          next: const Duration(seconds: 60),
          duration: dur,
        ),
        isFalse,
      );
    });

    test('时长未知时保守判定：仅回到开头且此前看过 30s 以上才重置', () {
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 60),
          next: const Duration(seconds: 8),
          duration: Duration.zero,
        ),
        isTrue,
      );
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 20),
          next: const Duration(seconds: 5),
          duration: Duration.zero,
        ),
        isFalse,
      );
      expect(
        shouldResetProgress(
          previous: const Duration(seconds: 60),
          next: const Duration(seconds: 20),
          duration: Duration.zero,
        ),
        isFalse,
      );
    });
  });

  group('CacheService 单调合并写入', () {
    Future<CacheService> build() async {
      SharedPreferences.setMockInitialValues({});
      return CacheService(await SharedPreferences.getInstance());
    }

    test('后退的小位置被忽略，较大位置正常落盘', () async {
      final service = await build();
      await service.saveEpisodeProgress('v1', 1, 120000);
      await service.saveEpisodeProgress('v1', 1, 30000);
      expect(service.episodeProgressOf('v1', 1)?.positionMs, 120000);
      await service.saveEpisodeProgress('v1', 1, 130000);
      expect(service.episodeProgressOf('v1', 1)?.positionMs, 130000);
    });

    test('重置标记可覆盖更大进度，用于显式重播/回拖', () async {
      final service = await build();
      await service.saveEpisodeProgress('v1', 1, 120000);
      await service.saveEpisodeProgress('v1', 1, 2000, reset: true);
      expect(service.episodeProgressOf('v1', 1)?.positionMs, 2000);
    });

    test('占位目标不覆盖已有真实进度，也不抢占作品最近索引', () async {
      final service = await build();
      await service.saveEpisodeProgress('v1', 3, 60000);
      await service.saveEpisodeProgress('v1', 2, 0, placeholder: true);
      expect(service.episodeProgressOf('v1', 3)?.positionMs, 60000);
      expect(service.progressOf('v1')?.ep, 3);
      expect(service.progressOf('v1')?.positionMs, 60000);
    });

    test('单集键与作品级索引持久化带元信息，兼容旧格式', () async {
      SharedPreferences.setMockInitialValues({
        'hg_ep_progress_v1_1': '{"ep":1,"pos":45000}',
      });
      final service = CacheService(await SharedPreferences.getInstance());
      final detailed = service.detailedProgressOf('v1', 1);
      expect(detailed?.positionMs, 45000);
      expect(detailed?.updatedAt, isNull);
      await service.saveProgress('v1', 1, 50000);
      final saved = service.detailedProgressOf('v1', 1);
      expect(saved?.positionMs, 50000);
      expect(saved?.updatedAt, isNotNull);
    });
  });
}

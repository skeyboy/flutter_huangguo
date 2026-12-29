import 'package:flutter_test/flutter_test.dart';
import 'package:hg_cache/hg_cache.dart';

import '../lib/src/features/player/player_resume.dart';

void main() {
  const episodes = [1, 2, 3, 4, 5];

  group('resolvePlaybackResume', () {
    test('首次进入纠正到上次观看集数并续播', () {
      final r = resolvePlaybackResume(
        requestedEp: 1,
        saved: const PlayProgress(ep: 3, positionMs: 125000),
        playableEpisodes: episodes,
        allowEpisodeRedirect: true,
      );
      expect(r.ep, 3);
      expect(r.startAt, const Duration(milliseconds: 125000));
    });

    test('页内手动切集不覆盖用户选择的集数', () {
      final r = resolvePlaybackResume(
        requestedEp: 2,
        saved: const PlayProgress(ep: 3, positionMs: 125000),
        playableEpisodes: episodes,
      );
      expect(r.ep, 2);
      expect(r.startAt, isNull);
    });

    test('切回已保存进度的同一集时续播', () {
      final r = resolvePlaybackResume(
        requestedEp: 3,
        saved: const PlayProgress(ep: 3, positionMs: 45000),
        playableEpisodes: episodes,
      );
      expect(r.ep, 3);
      expect(r.startAt, const Duration(seconds: 45));
    });

    test('过短进度与不存在集数不续播', () {
      final short = resolvePlaybackResume(
        requestedEp: 1,
        saved: const PlayProgress(ep: 3, positionMs: 500),
        playableEpisodes: episodes,
        allowEpisodeRedirect: true,
      );
      expect(short.ep, 1);
      expect(short.startAt, isNull);

      final invalid = resolvePlaybackResume(
        requestedEp: 1,
        saved: const PlayProgress(ep: 99, positionMs: 45000),
        playableEpisodes: episodes,
        allowEpisodeRedirect: true,
      );
      expect(invalid.ep, 1);
      expect(invalid.startAt, isNull);
    });

    test('按集独立进度：滑到新集后再滑回旧集仍恢复旧集位置', () {
      final epProgress = {
        1: const PlayProgress(ep: 1, positionMs: 120000),
        2: const PlayProgress(ep: 2, positionMs: 5000),
      };
      final r = resolvePlaybackResume(
        requestedEp: 1,
        saved: const PlayProgress(ep: 2, positionMs: 5000),
        playableEpisodes: episodes,
        episodeProgressOf: (ep) => epProgress[ep],
      );
      expect(r.ep, 1);
      expect(r.startAt, const Duration(seconds: 120));
    });

    test('接近片尾的进度从头播放', () {
      final r = resolvePlaybackResume(
        requestedEp: 3,
        saved: const PlayProgress(ep: 3, positionMs: 119000),
        playableEpisodes: episodes,
        duration: const Duration(seconds: 120),
      );
      expect(r.ep, 3);
      expect(r.startAt, isNull);
    });
  });
}

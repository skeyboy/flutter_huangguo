import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/src/features/player/player_widgets.dart';

void main() {
  Widget buildBar({
    required String episodesLabel,
    required String lockLabel,
    required String speedLabel,
    required String moreLabel,
    required String commentLabel,
    required String backLabel,
    bool showBackItem = true,
    VoidCallback? onPrevEpisode,
    VoidCallback? onNextEpisode,
    bool canPrevEpisode = false,
    bool canNextEpisode = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: LandscapeControlBar(
            position: const Duration(minutes: 3, seconds: 24),
            duration: const Duration(hours: 1, minutes: 12, seconds: 8),
            accent: Colors.red,
            playing: true,
            speed: 1.0,
            playbackSpeeds: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0],
            episodesLabel: episodesLabel,
            lockLabel: lockLabel,
            speedLabel: speedLabel,
            moreLabel: moreLabel,
            commentLabel: commentLabel,
            backLabel: backLabel,
            showBackItem: showBackItem,
            onPrevEpisode: onPrevEpisode,
            onNextEpisode: onNextEpisode,
            canPrevEpisode: canPrevEpisode,
            canNextEpisode: canNextEpisode,
            onPlayPause: () {},
            onSeekStart: (_) {},
            onSeekPreview: (_) {},
            onSeekEnd: (_) {},
            onSpeedSelected: (_) {},
            onEpisodesTap: () {},
            onLockTap: () {},
            onMoreSelected: (_) {},
          ),
        ),
      ),
    );
  }

  const labelSets = <String, Map<String, String>>{
    'zh': {
      'episodesLabel': '选集',
      'lockLabel': '锁屏',
      'speedLabel': '倍速',
      'moreLabel': '更多',
      'commentLabel': '评论',
      'backLabel': '竖屏观看',
    },
    'en': {
      'episodesLabel': 'Episodes',
      'lockLabel': 'Lock',
      'speedLabel': 'Speed',
      'moreLabel': 'More',
      'commentLabel': 'Comment',
      'backLabel': 'Portrait',
    },
  };

  for (final entry in labelSets.entries) {
    for (final size in <Size>[
      const Size(320, 240),
      const Size(360, 280),
      const Size(480, 320),
      const Size(640, 360),
      const Size(844, 390),
      const Size(960, 540),
    ]) {
      testWidgets(
        'landscape control bar (${entry.key}) fits ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            buildBar(
              episodesLabel: entry.value['episodesLabel']!,
              lockLabel: entry.value['lockLabel']!,
              speedLabel: entry.value['speedLabel']!,
              moreLabel: entry.value['moreLabel']!,
              commentLabel: entry.value['commentLabel']!,
              backLabel: entry.value['backLabel']!,
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.byIcon(Icons.playlist_play_rounded), findsOneWidget);
          expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
          expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
        },
      );
    }
  }

  testWidgets('landscape control bar works without portrait exit', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 260));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildBar(
        episodesLabel: '选集',
        lockLabel: '锁屏',
        speedLabel: '倍速',
        moreLabel: '更多',
        commentLabel: '评论',
        backLabel: '竖屏观看',
        showBackItem: false,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
  });

  testWidgets('landscape control bar prev/next episode buttons respect availability',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var prev = 0;
    var next = 0;
    await tester.pumpWidget(
      buildBar(
        episodesLabel: '选集',
        lockLabel: '锁屏',
        speedLabel: '倍速',
        moreLabel: '更多',
        commentLabel: '评论',
        backLabel: '竖屏观看',
        onPrevEpisode: () => prev++,
        onNextEpisode: () => next++,
        canPrevEpisode: false,
        canNextEpisode: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.skip_previous_rounded));
    await tester.pump();
    expect(prev, 0);
    await tester.tap(find.byIcon(Icons.skip_next_rounded));
    await tester.pump();
    expect(next, 1);
  });
}

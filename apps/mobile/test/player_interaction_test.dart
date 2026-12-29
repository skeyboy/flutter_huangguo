import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../lib/src/features/player/player_widgets.dart';
import '../lib/src/providers/auth_provider.dart';
import '../lib/src/widgets/interaction_bar.dart';

/// 测试用登录态：避免依赖安全存储 / 网络。
class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async =>
      const AuthState(user: null, loggedIn: false, revision: 0);
}

Widget _wrap(Widget child) => ProviderScope(
      overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
      child: TranslationProvider(
        child: MaterialApp(
          home: Scaffold(backgroundColor: Colors.black, body: child),
        ),
      ),
    );

/// 复用播放页同款右侧竖向互动栏布局，验证控制层显隐门控与点击穿透。
Widget _portraitInteractionBar({
  required VoidCallback onCommentTap,
  required VoidCallback onEpisodeTap,
}) {
  return Positioned(
    key: const Key('interaction-bar'),
    right: 8,
    top: 56,
    bottom: 136,
    child: Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: IgnorePointer(
          ignoring: false,
          child: InteractionBar(
            key: const ValueKey('player-portrait-interaction'),
            videoId: 'drama-test',
            ep: 1,
            likeCount: 12,
            collectCount: 3,
            commentCount: 4,
            dark: true,
            compact: true,
            vertical: true,
            showRating: false,
            onCommentTap: onCommentTap,
            onEpisodeTap: onEpisodeTap,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    if (!GetIt.I.isRegistered<HgRuntimeConfig>()) {
      GetIt.I.registerSingleton<HgRuntimeConfig>(HgRuntimeConfig());
    }
  });

  testWidgets('portrait interaction bar stays visible and tappable when controls hidden',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var comments = 0;
    var episodes = 0;
    await tester.pumpWidget(
      _wrap(
        PlayerControlOverlay(
          showControls: false,
          landscape: false,
          locked: false,
          chrome: const KeyedSubtree(
            key: Key('chrome'),
            child: Center(child: Icon(Icons.play_arrow_rounded)),
          ),
          portraitInteractionBar: _portraitInteractionBar(
            onCommentTap: () => comments++,
            onEpisodeTap: () => episodes++,
          ),
          portraitBottomInfo: const Positioned(
            key: Key('bottom-info'),
            left: 16,
            right: 92,
            bottom: 36,
            child: IgnorePointer(child: Text('第 1 集 · 测试短剧')),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    // 控制层已淡出且不接收点击
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('player-chrome-gate'))).ignoring,
      isTrue,
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byKey(const Key('player-chrome-opacity'))).opacity,
      0,
    );

    // 右侧互动栏常显：点赞 / 收藏 / 评论 / 选集均在，且未被 IgnorePointer 屏蔽
    expect(find.byType(InteractionBar), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.playlist_play_rounded), findsOneWidget);
    expect(find.byKey(const Key('bottom-info')), findsOneWidget);
    final barIgnore = tester.widget<IgnorePointer>(
      find.descendant(
        of: find.byKey(const Key('interaction-bar')),
        matching: find.byType(IgnorePointer),
      ),
    );
    expect(barIgnore.ignoring, isFalse);

    // 隐藏控制层时点击互动栏仍能触发回调（点击穿透正常）
    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pump();
    expect(comments, 1);
    await tester.tap(find.byIcon(Icons.playlist_play_rounded));
    await tester.pump();
    expect(episodes, 1);
  });

  testWidgets('portrait interaction bar is not duplicated when controls shown',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _wrap(
        PlayerControlOverlay(
          showControls: true,
          landscape: false,
          locked: false,
          chrome: const KeyedSubtree(
            key: Key('chrome'),
            child: Center(child: Icon(Icons.pause_rounded)),
          ),
          portraitInteractionBar: _portraitInteractionBar(
            onCommentTap: () {},
            onEpisodeTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(InteractionBar), findsOneWidget);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('player-chrome-gate'))).ignoring,
      isFalse,
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byKey(const Key('player-chrome-opacity'))).opacity,
      1,
    );
  });

  testWidgets('landscape controls auto-hide and reveal', (tester) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Widget buildOverlay(bool visible) => _wrap(
          PlayerControlOverlay(
            showControls: visible,
            landscape: true,
            locked: false,
            chrome: const KeyedSubtree(
              key: Key('chrome'),
              child: Center(child: Icon(Icons.settings_rounded)),
            ),
            portraitInteractionBar: _portraitInteractionBar(
              onCommentTap: () {},
              onEpisodeTap: () {},
            ),
            portraitBottomInfo: const Positioned(
              key: Key('bottom-info'),
              bottom: 0,
              child: Text('info'),
            ),
          ),
        );

    await tester.pumpWidget(buildOverlay(false));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('player-chrome-gate'))).ignoring,
      isTrue,
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byKey(const Key('player-chrome-opacity'))).opacity,
      0,
    );
    // 横屏不常驻竖屏互动栏与底部信息，避免遮挡
    expect(find.byType(InteractionBar), findsNothing);
    expect(find.byKey(const Key('bottom-info')), findsNothing);

    await tester.pumpWidget(buildOverlay(true));
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester.widget<IgnorePointer>(find.byKey(const Key('player-chrome-gate'))).ignoring,
      isFalse,
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byKey(const Key('player-chrome-opacity'))).opacity,
      1,
    );
  });

  testWidgets('locked player hides all persistent controls', (tester) async {
    await tester.pumpWidget(
      _wrap(
        PlayerControlOverlay(
          showControls: false,
          landscape: true,
          locked: true,
          chrome: const KeyedSubtree(key: Key('chrome'), child: SizedBox()),
          portraitInteractionBar: _portraitInteractionBar(
            onCommentTap: () {},
            onEpisodeTap: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('chrome')), findsNothing);
    expect(find.byType(InteractionBar), findsNothing);
  });

  testWidgets('vertical InteractionBar exposes like semantics and tappable like button',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _wrap(
        Stack(
          fit: StackFit.expand,
          children: [
            _portraitInteractionBar(
              onCommentTap: () {},
              onEpisodeTap: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final likeSemantics = find.byWidgetPredicate(
      (w) => w is Semantics && (w.properties.label ?? '').startsWith('点赞'),
    );
    expect(likeSemantics, findsOneWidget);
    expect(
      find.descendant(
        of: likeSemantics,
        matching: find.byWidgetPredicate(
          (w) => w is InkWell && w.onTap != null,
        ),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
  });

  testWidgets('LikeHeartBurst animates once then disappears', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox.expand(
            child: LikeHeartBurst(
              key: const ValueKey(1),
              position: const Offset(120, 240),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);
  });

  testWidgets('PlayerPlayPauseButton reflects paused visual state',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PlayerPlayPauseButton(
              playing: false,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PlayerPlayPauseButton(
              playing: true,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });
}

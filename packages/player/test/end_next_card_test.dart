import 'package:flutter_test/flutter_test.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => TranslationProvider(
      child: MaterialApp(home: Scaffold(body: Center(child: child))),
    );

void main() {
  setUpAll(() async => await LocaleSettings.setLocale(AppLocale.zh));

  testWidgets('下集预告卡展示集标题与预告标签，点击切下一集', (tester) async {
    final t = Translations();
    var taps = 0;
    var replays = 0;
    await tester.pumpWidget(
      _wrap(
        PlayerEndNextCard(
          t: t,
          kind: PlayerEndNextKind.nextEpisode,
          title: '第二集 · 反转',
          subtitle: t.player.nextCountdown,
          onTap: () => taps++,
          onReplay: () => replays++,
        ),
      ),
    );

    expect(find.byKey(PlayerEndNextCard.cardKey), findsOneWidget);
    expect(find.text(t.player.nextEpisodePreview), findsOneWidget);
    expect(find.byKey(PlayerEndNextCard.titleKey), findsOneWidget);
    expect(find.text('第二集 · 反转'), findsOneWidget);

    await tester.tap(find.byKey(PlayerEndNextCard.tapKey));
    await tester.tap(find.byKey(PlayerEndNextCard.replayKey));
    expect(taps, 1);
    expect(replays, 1);
  });

  testWidgets('推荐下一部卡展示作品标题并支持直接播放', (tester) async {
    final t = Translations();
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        PlayerEndNextCard(
          t: t,
          kind: PlayerEndNextKind.recommendation,
          title: '下一部好剧',
          coverUrl: '',
          onTap: () => taps++,
          onReplay: () {},
        ),
      ),
    );

    expect(find.text(t.player.recommendNext), findsOneWidget);
    expect(find.text('下一部好剧'), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_filled_rounded), findsOneWidget);

    await tester.tap(find.byKey(PlayerEndNextCard.tapKey));
    expect(taps, 1);
  });

  testWidgets('加载态仅展示进度指示与重播，不提供无效点击', (tester) async {
    final t = Translations();
    await tester.pumpWidget(
      _wrap(
        PlayerEndNextCard(
          t: t,
          kind: PlayerEndNextKind.recommendation,
          title: t.player.recommendNext,
          loading: true,
          onReplay: () {},
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_filled_rounded), findsNothing);
  });

  testWidgets('提前推荐小窗展示关闭提示入口并替代重播按钮', (tester) async {
    final t = Translations();
    var dismissCount = 0;
    await tester.pumpWidget(
      _wrap(
        PlayerEndNextCard(
          t: t,
          kind: PlayerEndNextKind.recommendation,
          title: '下一部好剧',
          onReplay: () {},
          onDismiss: () => dismissCount++,
        ),
      ),
    );

    expect(find.byKey(PlayerEndNextCard.dismissKey), findsOneWidget);
    expect(find.byKey(PlayerEndNextCard.replayKey), findsNothing);
    expect(find.text(t.player.dismissHint), findsOneWidget);

    await tester.tap(find.byKey(PlayerEndNextCard.dismissKey));
    expect(dismissCount, 1);
  });
}

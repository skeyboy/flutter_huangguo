import 'package:flutter_test/flutter_test.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/src/features/player/player_widgets.dart';

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  Widget wrap({
    required ValueChanged<String> onSelected,
    double speed = 1.0,
    bool autoPlayNext = true,
    bool showLandscape = true,
  }) {
    return TranslationProvider(
      child: MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Builder(
            builder: (context) => Center(
              child: PlayerPortraitMoreMenu(
                t: Translations.of(context),
                speed: speed,
                playbackSpeeds: const [0.75, 1.0, 1.25, 1.5, 2.0],
                autoPlayNext: autoPlayNext,
                showLandscape: showLandscape,
                onSelected: onSelected,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('竖屏更多菜单提供倍速/自动连播/评论/横屏并回传菜单值', (tester) async {
    final selected = <String>[];
    await tester.pumpWidget(
      wrap(onSelected: selected.add, speed: 1.25),
    );

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.menuButtonKey));
    await tester.pumpAndSettle();

    // 倍速分组与 5 档选项、当前档位带选中标记。
    expect(find.text('倍速'), findsOneWidget);
    for (final s in ['0.75x', '1.0x', '1.25x', '1.5x', '2.0x']) {
      expect(find.text(s), findsWidgets, reason: '缺少倍速档 $s');
    }
    expect(find.text('倍速'), findsOneWidget);
    expect(find.text('自动连播 · 开'), findsOneWidget);
    expect(find.text('评论'), findsOneWidget);
    expect(find.text('横屏观看'), findsOneWidget);

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.speedItemKey(1.5)));
    await tester.pumpAndSettle();
    expect(selected, ['speed:1.5']);

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.menuButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PlayerPortraitMoreMenu.autoNextItemKey));
    await tester.pumpAndSettle();
    expect(selected, ['speed:1.5', 'autoNext']);

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.menuButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PlayerPortraitMoreMenu.commentItemKey));
    await tester.pumpAndSettle();
    expect(selected, ['speed:1.5', 'autoNext', 'comment']);

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.menuButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PlayerPortraitMoreMenu.landscapeItemKey));
    await tester.pumpAndSettle();
    expect(selected, ['speed:1.5', 'autoNext', 'comment', 'landscape']);
  });

  testWidgets('自动连播关闭显示关、禁止横屏时隐藏横屏项、非 1x 显示倍速角标', (tester) async {
    await tester.pumpWidget(
      wrap(
        onSelected: (_) {},
        speed: 1.5,
        autoPlayNext: false,
        showLandscape: false,
      ),
    );

    expect(find.text('1.5x'), findsOneWidget);

    await tester.tap(find.byKey(PlayerPortraitMoreMenu.menuButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('自动连播 · 关'), findsOneWidget);
    expect(find.byKey(PlayerPortraitMoreMenu.landscapeItemKey), findsNothing);
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_desktop/src/features/detail/interaction_bar.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_desktop_repo.dart';

VideoDetail _detail({
  bool liked = false,
  bool collected = false,
  int like = 10,
  int collect = 5,
  List<String>? tags,
  int? authorId,
  String? authorName,
}) =>
    VideoDetail(
      id: 'v1',
      title: '互动测试作品',
      cover: '',
      like: like,
      collect: collect,
      liked: liked,
      collected: collected,
      commentCount: 3,
      authorId: authorId,
      authorName: authorName,
      tags: tags,
      episodes: const [
        EpisodeItem(epNum: 1, status: 1),
        EpisodeItem(epNum: 2, status: 1),
      ],
    );

Future<void> _pumpDetail(WidgetTester tester) async {
  tester.view.physicalSize = const Size(980, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const VideoDetailPage(id: 'v1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('点赞先乐观更新，远端失败后回退并提示', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    final completer = Completer<void>();
    deps.repo.onSetLike = (_, __, ___) => completer.future;

    await _pumpDetail(tester);
    expect(find.text('点赞 10'), findsOneWidget);

    await tester.tap(find.byKey(DesktopDetailKeys.like));
    await tester.pump();
    // 乐观更新：图标与计数先变
    expect(find.text('点赞 11'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up), findsOneWidget);
    expect(deps.repo.calls, contains('setLike:v1:true'));

    completer.completeError(StateError('network down'));
    await tester.pumpAndSettle();
    expect(find.text('点赞 10'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    expect(find.textContaining('操作失败'), findsOneWidget);
  });

  testWidgets('点赞成功保持选中态', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();

    await _pumpDetail(tester);
    await tester.tap(find.byKey(DesktopDetailKeys.like));
    await tester.pumpAndSettle();

    expect(find.text('点赞 11'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up), findsOneWidget);
    expect(deps.repo.calls.where((c) => c == 'setLike:v1:true'), hasLength(1));
  });

  testWidgets('收藏乐观更新并在失败后回退', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    final completer = Completer<void>();
    deps.repo.onSetCollect = (_, __, ___) => completer.future;

    await _pumpDetail(tester);
    expect(find.text('收藏 5'), findsOneWidget);

    await tester.tap(find.byKey(DesktopDetailKeys.collect));
    await tester.pump();
    expect(find.text('收藏 6'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
    expect(deps.repo.calls, contains('setCollect:v1:true'));

    completer.completeError(StateError('boom'));
    await tester.pumpAndSettle();
    expect(find.text('收藏 5'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    expect(find.textContaining('操作失败'), findsOneWidget);
  });

  testWidgets('评分乐观更新为所选星数，失败回退到原评分', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    final completer = Completer<void>();
    deps.repo.onRate = (_, __) => completer.future;

    await _pumpDetail(tester);
    expect(find.byIcon(Icons.star), findsNothing);
    expect(find.byIcon(Icons.star_border), findsNWidgets(5));

    await tester.tap(find.byKey(DesktopDetailKeys.rate(4)));
    await tester.pump();
    expect(find.byIcon(Icons.star), findsNWidgets(4));
    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(deps.repo.calls, contains('rate:v1:4.0'));

    completer.completeError(StateError('rate failed'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star), findsNothing);
    expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    expect(find.textContaining('操作失败'), findsOneWidget);
  });

  testWidgets('评分成功提示并保留星数', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();

    await _pumpDetail(tester);
    await tester.tap(find.byKey(DesktopDetailKeys.rate(5)));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star), findsNWidgets(5));
    expect(find.text('评分成功'), findsOneWidget);
    expect(deps.repo.calls, contains('rate:v1:5.0'));
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_desktop/src/features/detail/comment_dialog.dart';
import 'package:hg_desktop/src/features/detail/interaction_bar.dart';
import 'package:hg_desktop/src/features/detail/video_detail_page.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_desktop_repo.dart';

CommentItem _comment(int id, String content, {String user = '小明'}) =>
    CommentItem(
      id: id,
      content: content,
      userName: user,
      createdAt: '2026-12-24 18:35:40',
    );

VideoDetail _detail() => const VideoDetail(
      id: 'v1',
      title: '评论测试作品',
      cover: '',
      commentCount: 2,
      episodes: [EpisodeItem(epNum: 1, status: 1)],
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

Future<void> _openComments(WidgetTester tester) async {
  await tester.tap(find.byKey(DesktopDetailKeys.comment));
  await tester.pumpAndSettle();
  expect(find.byKey(DesktopCommentKeys.dialog), findsOneWidget);
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('评论弹窗首屏加载并支持分页加载更多', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    deps.repo.onComments = (videoId, page, size) async {
      if (page == 1) {
        return Paged<CommentItem>(
          items: [_comment(1, '第一条评论')],
          page: 1,
          pages: 2,
          total: 2,
        );
      }
      return Paged<CommentItem>(
        items: [_comment(2, '第二条评论')],
        page: 2,
        pages: 2,
        total: 2,
      );
    };

    await _pumpDetail(tester);
    await _openComments(tester);

    expect(find.text('第一条评论'), findsOneWidget);
    expect(find.byKey(DesktopCommentKeys.loadMore), findsOneWidget);

    await tester.tap(find.byKey(DesktopCommentKeys.loadMore));
    await tester.pumpAndSettle();

    expect(find.text('第二条评论'), findsOneWidget);
    expect(find.text('没有更多了'), findsOneWidget);
    expect(deps.repo.calls.where((c) => c.startsWith('comments:v1:')), [
      'comments:v1:1',
      'comments:v1:2',
    ]);
  });

  testWidgets('评论为空展示空态', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    deps.repo.onComments = (videoId, page, size) async => Paged<CommentItem>(
      items: const [],
      page: 1,
      pages: 1,
      total: 0,
    );

    await _pumpDetail(tester);
    await _openComments(tester);

    expect(find.byKey(DesktopCommentKeys.empty), findsOneWidget);
    expect(find.text('暂无评论'), findsOneWidget);
  });

  testWidgets('评论加载失败展示错误并支持重试', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    var attempts = 0;
    deps.repo.onComments = (videoId, page, size) async {
      attempts++;
      if (attempts == 1) throw StateError('comment boom');
      return Paged<CommentItem>(
        items: [_comment(1, '重试后评论')],
        page: 1,
        pages: 1,
        total: 1,
      );
    };

    await _pumpDetail(tester);
    await _openComments(tester);

    expect(find.byKey(DesktopCommentKeys.error), findsOneWidget);
    expect(find.textContaining('comment boom'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();

    expect(find.text('重试后评论'), findsOneWidget);
    expect(find.byKey(DesktopCommentKeys.error), findsNothing);
  });

  testWidgets('发表评论调用接口后刷新列表并清空输入', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    var posted = false;
    deps.repo.onComments = (videoId, page, size) async => Paged<CommentItem>(
      items: [
        if (posted) _comment(2, '刚刚发表的新评论'),
        _comment(1, '第一条评论'),
      ],
      page: 1,
      pages: 1,
      total: posted ? 2 : 1,
    );
    deps.repo.onPostComment = (videoId, content, ep, reply) async {
      posted = true;
      expect(content, '非常好看');
    };

    await _pumpDetail(tester);
    await _openComments(tester);

    await tester.enterText(find.byKey(DesktopCommentKeys.input), '非常好看');
    await tester.tap(find.byKey(DesktopCommentKeys.send));
    await tester.pumpAndSettle();

    expect(deps.repo.calls, contains('postComment:v1:非常好看'));
    expect(find.text('刚刚发表的新评论'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(DesktopCommentKeys.input),
    );
    expect(field.controller?.text, isEmpty);
  });

  testWidgets('发表评论失败提示错误且保留输入', (tester) async {
    final deps = await registerDesktopTestDeps();
    deps.repo.onDetail = (_) async => _detail();
    deps.repo.onComments = (videoId, page, size) async => Paged<CommentItem>(
      items: [_comment(1, '第一条评论')],
      page: 1,
      pages: 1,
      total: 1,
    );
    deps.repo.onPostComment = (_, __, ___, ____) async {
      throw StateError('post failed');
    };

    await _pumpDetail(tester);
    await _openComments(tester);

    await tester.enterText(find.byKey(DesktopCommentKeys.input), '会失败');
    await tester.tap(find.byKey(DesktopCommentKeys.send));
    await tester.pumpAndSettle();

    expect(find.textContaining('评论发表失败'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(DesktopCommentKeys.input),
    );
    expect(field.controller?.text, '会失败');
  });
}

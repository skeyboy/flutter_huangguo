import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/mine/lists/library_list_view.dart';
import '../lib/src/providers/home_providers.dart';

class _Harness {
  AppDatabase? db;
  LocalLibraryRepository? repo;
  NativeDatabase? executor;

  Future<void> init() async {
    SharedPreferences.setMockInitialValues({});
    final getIt = GetIt.I;
    if (!getIt.isRegistered<SharedPreferences>()) {
      getIt.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance(),
      );
    }
    if (!getIt.isRegistered<HgRuntimeConfig>()) {
      getIt.registerSingleton<HgRuntimeConfig>(HgRuntimeConfig());
    }
    executor = NativeDatabase.memory();
    db = AppDatabase(executor!);
    repo = LocalLibraryRepository(db!, getIt<SharedPreferences>());
    await db!.select(db!.appAccounts).get();
    if (getIt.isRegistered<LocalLibraryRepository>()) {
      await getIt.unregister<LocalLibraryRepository>();
    }
    getIt.registerSingleton<LocalLibraryRepository>(repo!);
  }

  Future<void> close() async {
    await repo?.dispose();
    await executor?.close();
    final getIt = GetIt.I;
    if (getIt.isRegistered<LocalLibraryRepository>()) {
      await getIt.unregister<LocalLibraryRepository>();
    }
  }
}

Widget _wrap(Widget child) => TranslationProvider(
  child: ProviderScope(
    overrides: [
      categoriesProvider.overrideWith((ref) async => const <CategoryItem>[]),
    ],
    child: MaterialApp(
      // 测试中不经 AssetsBundle 加载 material_ui 的 ink_sparkle 着色器
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: Scaffold(body: child),
    ),
  ),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Harness h;

  setUp(() async {
    LocaleSettings.setLocale(AppLocale.zh);
    h = _Harness();
    await h.init();
  });

  /// 卸载 widget 树并排空 drift 关闭查询流时排入的零延迟 Timer。
  void addDrainTearDown(WidgetTester tester) {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await h.close();
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('SQLite 历史记录直接渲染到我的列表，筛选与删除即时反馈', (
    tester,
  ) async {
    addDrainTearDown(tester);
    await h.repo!.recordHistory(
      videoId: 'v1',
      ep: 3,
      episodeCount: 10,
      title: '都市逆袭',
      categoryName: '10',
    );
    await h.repo!.recordHistory(
      videoId: 'v2',
      ep: 10,
      episodeCount: 10,
      title: '古装传奇',
      finished: true,
    );

    await tester.pumpWidget(
      _wrap(
        CustomScrollView(
          slivers: [
            LibraryListSliver(
              kind: LibraryKind.history,
              streamFactory: (repo) => repo.watchHistory(),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('都市逆袭'), findsOneWidget);
    expect(find.text('古装传奇'), findsOneWidget);
    expect(find.text('全部（2）'), findsOneWidget);
    expect(find.text('已看完'), findsWidgets);

    // 筛选「已看完」只保留 v2
    await tester.tap(find.widgetWithText(ChoiceChip, '已看完'));
    await tester.pumpAndSettle();
    expect(find.text('古装传奇'), findsOneWidget);
    expect(find.text('都市逆袭'), findsNothing);

    // 回到全部并删除历史
    await tester.tap(find.widgetWithText(ChoiceChip, '全部（2）'));
    await tester.pumpAndSettle();
    final deleteIcon = find.byIcon(Icons.delete_outline).first;
    await tester.tap(deleteIcon);
    await tester.pumpAndSettle();
    expect(await h.repo!.countOf(LibraryKind.history), 1);
    expect(find.text('都市逆袭').evaluate().isEmpty ||
        find.text('古装传奇').evaluate().isEmpty, isTrue);
  });

  testWidgets('收藏卡片删除按钮取消本地收藏', (tester) async {
    addDrainTearDown(tester);
    await h.repo!.setCollected(videoId: 'v9', value: true, title: '我的收藏剧');

    await tester.pumpWidget(
      _wrap(
        CustomScrollView(
          slivers: [
            LibraryListSliver(
              kind: LibraryKind.collect,
              streamFactory: (repo) => repo.watchCollects(),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('我的收藏剧'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();

    expect(await h.repo!.countOf(LibraryKind.collect), 0);
    expect(find.text('我的收藏剧'), findsNothing);
    expect(find.text(t.myList.empty), findsOneWidget);
  });

  testWidgets('空态不要求登录：本地列表直接展示空态，不出现登录引导', (tester) async {
    addDrainTearDown(tester);
    await tester.pumpWidget(
      _wrap(
        CustomScrollView(
          slivers: [
            LibraryListSliver(
              kind: LibraryKind.like,
              streamFactory: (repo) => repo.watchLikes(),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(t.myList.empty), findsOneWidget);
    expect(find.text(t.myList.loginHint), findsNothing);
    expect(find.text(t.myList.goLogin), findsNothing);
    expect(find.text(t.myList.needLogin), findsNothing);
  });

  testWidgets('流出错时显示错误态，点击重试重新订阅', (tester) async {
    addDrainTearDown(tester);
    var calls = 0;
    Stream<List<LibraryItem>> factory(LocalLibraryRepository repo) {
      calls++;
      if (calls == 1) {
        return Stream<List<LibraryItem>>.error(Exception('boom'));
      }
      return repo.watchHistory();
    }

    await tester.pumpWidget(
      _wrap(
        CustomScrollView(
          slivers: [
            LibraryListSliver(
              kind: LibraryKind.history,
              streamFactory: factory,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(t.myList.loadFailed), findsOneWidget);
    expect(find.text(t.common.retry), findsOneWidget);

    await h.repo!.recordHistory(videoId: 'v3', ep: 1, title: '重试后可见');
    await tester.tap(find.widgetWithText(OutlinedButton, t.common.retry));
    await tester.pumpAndSettle();

    expect(find.text('重试后可见'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('authRevision 变化时重建订阅并刷新数据', (tester) async {
    addDrainTearDown(tester);
    var subscriptions = 0;
    Stream<List<LibraryItem>> factory(LocalLibraryRepository repo) {
      subscriptions++;
      return repo.watchHistory();
    }

    Widget buildPage(int revision) => _wrap(
      CustomScrollView(
        slivers: [
          LibraryListSliver(
            kind: LibraryKind.history,
            streamFactory: factory,
            authRevision: revision,
            key: const ValueKey('list'),
          ),
        ],
      ),
    );

    await tester.pumpWidget(buildPage(1));
    await tester.pumpAndSettle();
    await h.repo!.recordHistory(videoId: 'v4', ep: 1, title: '账号一历史');
    await tester.pumpAndSettle();
    expect(find.text('账号一历史'), findsOneWidget);
    expect(subscriptions, 1);

    await tester.pumpWidget(buildPage(2));
    await tester.pumpAndSettle();
    expect(subscriptions, 2);
    expect(find.text('账号一历史'), findsOneWidget);
  });
}

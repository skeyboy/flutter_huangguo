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

import '../lib/src/features/mine/mine_page.dart';
import '../lib/src/providers/auth_provider.dart';
import '../lib/src/providers/home_providers.dart';

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this.value);

  final AuthState value;

  @override
  Future<AuthState> build() async => value;

  @override
  Future<void> refresh() async {}
}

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

Widget _wrap(Widget child, AuthState auth) => TranslationProvider(
  child: ProviderScope(
    overrides: [
      authProvider.overrideWith(() => _FakeAuthNotifier(auth)),
      categoriesProvider.overrideWith((ref) async => const <CategoryItem>[]),
    ],
    child: MaterialApp(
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

  void addDrainTearDown(WidgetTester tester) {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await h.close();
      await tester.pump(Duration.zero);
    });
  }

  testWidgets('未登录态展示资料引导、四个 Tab 与 SQLite 历史数据', (tester) async {
    addDrainTearDown(tester);
    await h.repo!.recordHistory(
      videoId: 'v1',
      ep: 2,
      episodeCount: 12,
      title: '首页看过的短剧',
    );

    await tester.pumpWidget(
      _wrap(
        const MinePage(),
        const AuthState(user: null, loggedIn: false, revision: 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(t.nav.mine), findsOneWidget);
    expect(find.text(t.mine.guest), findsOneWidget);
    expect(find.text(t.mine.guestHint), findsOneWidget);
    expect(find.text(t.mine.login), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    expect(find.text(t.mine.logout), findsNothing);

    for (final label in [
      t.myList.history,
      t.myList.collect,
      t.myList.like,
      t.myList.follow,
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('首页看过的短剧'), findsOneWidget);
    // 列表不要求登录：空 Tab 展示普通空态，不出现登录引导/去登录
    await tester.tap(find.text(t.myList.follow).first);
    await tester.pumpAndSettle();
    expect(find.text(t.myList.empty), findsWidgets);
    expect(find.text(t.myList.loginHint), findsNothing);
    expect(find.text(t.myList.goLogin), findsNothing);
  });

  testWidgets('登录态展示资料与退出入口，切换 Tab 展示对应本地数据', (
    tester,
  ) async {
    addDrainTearDown(tester);
    await h.repo!.setCollected(videoId: 'v8', value: true, title: '收藏的剧');

    final auth = AuthState(
      user: UserProfile.fromJson({
        'id': 7,
        'username': 'huangguo',
        'nickname': '黄果用户',
        'sign': '每天追剧',
        'avatar_color': '#FF5500',
      }),
      loggedIn: true,
      revision: 2,
    );

    await tester.pumpWidget(_wrap(const MinePage(), auth));
    await tester.pumpAndSettle();

    expect(find.text('黄果用户'), findsOneWidget);
    expect(find.text('每天追剧'), findsOneWidget);
    expect(find.text(t.mine.edit), findsOneWidget);
    expect(find.text(t.mine.logout), findsOneWidget);

    await tester.tap(find.text(t.myList.collect).first);
    await tester.pumpAndSettle();
    expect(find.text('收藏的剧'), findsOneWidget);
  });

  testWidgets('挂载我的页后新增 SQLite 历史会实时出现在列表中', (tester) async {
    addDrainTearDown(tester);
    await tester.pumpWidget(
      _wrap(
        const MinePage(),
        const AuthState(user: null, loggedIn: false, revision: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(t.myList.empty), findsWidgets);

    await h.repo!.recordHistory(
      videoId: 'v_live',
      ep: 1,
      title: '实时写入的历史',
    );
    await tester.pumpAndSettle();

    expect(find.text('实时写入的历史'), findsOneWidget);
  });

  testWidgets('登录绑定切换账号后，我的页列表随 revision 展示新账号数据', (
    tester,
  ) async {
    addDrainTearDown(tester);
    await h.repo!.recordHistory(
      videoId: 'v_anon',
      ep: 1,
      title: '匿名历史',
    );
    await tester.pumpWidget(
      _wrap(
        const MinePage(),
        const AuthState(user: null, loggedIn: false, revision: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('匿名历史'), findsOneWidget);

    // 模拟登录绑定远端账号：匿名数据合并后 activeUid 切换
    await h.repo!.bindAccount('remote_42');
    await h.repo!.recordHistory(
      videoId: 'v_remote',
      ep: 1,
      title: '远端历史',
    );
    await tester.pumpWidget(
      _wrap(
        const MinePage(),
        AuthState(
          user: UserProfile.fromJson({
            'id': 42,
            'username': 'remote',
            'nickname': '远端用户',
          }),
          loggedIn: true,
          revision: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('匿名历史'), findsOneWidget);
    expect(find.text('远端历史'), findsOneWidget);
  });
}

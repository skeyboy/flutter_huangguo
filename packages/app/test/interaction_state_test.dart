import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/providers/auth_provider.dart';
import '../lib/src/widgets/interaction_bar.dart';

/// 测试用未登录态，点赞/收藏直接走本地 SQLite，不依赖网络。
class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async =>
      const AuthState(user: null, loggedIn: false, revision: 0);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  NativeDatabase? executor;
  LocalLibraryRepository? repo;

  setUp(() async {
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
    final db = AppDatabase(executor!);
    repo = LocalLibraryRepository(db, getIt<SharedPreferences>());
    await db.select(db.appAccounts).get();
    if (getIt.isRegistered<LocalLibraryRepository>()) {
      await getIt.unregister<LocalLibraryRepository>();
    }
    getIt.registerSingleton<LocalLibraryRepository>(repo!);
  });

  tearDown(() async {
    await repo?.dispose();
    await executor?.close();
    final getIt = GetIt.I;
    if (getIt.isRegistered<LocalLibraryRepository>()) {
      await getIt.unregister<LocalLibraryRepository>();
    }
  });

  Widget _bar({
    required String videoId,
    required int ep,
    ValueChanged<bool>? onLikedChanged,
    ValueChanged<bool>? onCollectedChanged,
  }) {
    return ProviderScope(
      overrides: [authProvider.overrideWith(_FakeAuthNotifier.new)],
      child: TranslationProvider(
        child: MaterialApp(
          home: Scaffold(
            body: InteractionBar(
              videoId: videoId,
              ep: ep,
              dark: true,
              compact: true,
              vertical: true,
              showRating: false,
              onLikedChanged: onLikedChanged,
              onCollectedChanged: onCollectedChanged,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('点赞收藏后同作品切集保留状态并同步回调，切作品才重置',
      (tester) async {
    final liked = <bool>[];
    final collected = <bool>[];
    await tester.pumpWidget(
      _bar(
        videoId: 'v1',
        ep: 1,
        onLikedChanged: liked.add,
        onCollectedChanged: collected.add,
      ),
    );
    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await tester.pumpAndSettle();

    expect(liked, [true]);
    expect(collected, [true]);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

    // 同作品切集：点赞/收藏为作品级状态，必须保留
    await tester.pumpWidget(
      _bar(
        videoId: 'v1',
        ep: 2,
        onLikedChanged: liked.add,
        onCollectedChanged: collected.add,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

    // 切换到另一个作品：按新作品初始值重置
    await tester.pumpWidget(_bar(videoId: 'v2', ep: 1));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
  });
}

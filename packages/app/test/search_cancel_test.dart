import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/search/search_page.dart';

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(FallbackClient fallback, EdgeClient edge, HgRuntimeConfig config)
      : super(fallback, edge, config);

  final List<String> searched = <String>[];
  Completer<void>? gate;

  @override
  Future<List<String>> searchHotWords() async => const ['热词A', '热词B'];

  @override
  Future<List<String>> searchHotTags() async => const ['标签A'];

  @override
  Future<SuggestResult> searchSuggest(String q) async =>
      const SuggestResult(words: ['联想词']);

  @override
  Future<Paged<VideoCard>> search(String q, int page) async {
    if (gate != null) await gate!.future;
    searched.add('$q#$page');
    return Paged<VideoCard>(
      items: [VideoCard(id: 'v-$q', title: '结果-$q', cover: '')],
      page: page,
      pages: 1,
      total: 1,
    );
  }
}

Future<_FakeRepo> _pumpSearchApp(WidgetTester tester) async {
  await GetIt.I.reset();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  final repo = _FakeRepo(fallback, edge, config);

  GetIt.I
    ..registerSingleton<HuangguoRepository>(repo)
    ..registerSingleton<CacheService>(CacheService(prefs))
    ..registerSingleton<HgRuntimeConfig>(config);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        // 测试中不经 AssetsBundle 加载 material_ui 的 ink_sparkle 着色器
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SearchPage(),
                ),
              ),
              child: const Text('打开搜索'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('打开搜索'));
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _submitKeyword(WidgetTester tester, String keyword) async {
  await tester.enterText(find.byType(TextField), keyword);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('搜索后可通过取消回到搜索前状态并再次搜索', (tester) async {
    final repo = await _pumpSearchApp(tester);

    // 初始发现态：显示热词，没有取消按钮
    expect(find.text('热词A'), findsOneWidget);
    expect(find.text('取消'), findsNothing);

    await _submitKeyword(tester, '喜剧');
    expect(find.text('搜索结果 · 喜剧'), findsOneWidget);
    expect(find.text('结果-喜剧'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(repo.searched, ['喜剧#1']);

    // 点击取消：清空输入与结果，恢复发现态
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(
      (find.byType(TextField).evaluate().single.widget as TextField)
          .controller!.text,
      isEmpty,
    );
    expect(find.text('热词A'), findsOneWidget);
    expect(find.text('搜索结果 · 喜剧'), findsNothing);
    expect(find.text('取消'), findsNothing);

    // 再次输入并执行搜索
    await _submitKeyword(tester, '悬疑');
    expect(find.text('搜索结果 · 悬疑'), findsOneWidget);
    expect(find.text('结果-悬疑'), findsOneWidget);
    expect(repo.searched, ['喜剧#1', '悬疑#1']);
  });

  testWidgets('清除按钮可取消搜索结果并保留输入焦点', (tester) async {
    final repo = await _pumpSearchApp(tester);
    await _submitKeyword(tester, '动作');
    expect(find.text('搜索结果 · 动作'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('热词A'), findsOneWidget);
    expect(find.text('搜索结果 · 动作'), findsNothing);
    expect((find.byType(TextField).evaluate().single.widget as TextField)
        .controller!.text, isEmpty);

    await _submitKeyword(tester, '爱情');
    expect(find.text('搜索结果 · 爱情'), findsOneWidget);
    expect(repo.searched, ['动作#1', '爱情#1']);
  });

  testWidgets('返回键先取消搜索，再退出搜索页', (tester) async {
    await _pumpSearchApp(tester);
    await _submitKeyword(tester, '科幻');
    expect(find.text('搜索结果 · 科幻'), findsOneWidget);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.maybePop();
    await tester.pumpAndSettle();

    // 仍在搜索页，但已回退到发现态
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.text('热词A'), findsOneWidget);
    expect(find.text('搜索结果 · 科幻'), findsNothing);

    navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsNothing);
    expect(find.text('打开搜索'), findsOneWidget);
  });

  testWidgets('搜索进行中取消后，迟到的结果不会覆盖发现态', (tester) async {
    final repo = await _pumpSearchApp(tester);
    final gate = Completer<void>();
    repo.gate = gate;

    await tester.enterText(find.byType(TextField), '慢查询');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();
    expect(find.text('取消'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('热词A'), findsOneWidget);
    expect(find.text('搜索结果 · 慢查询'), findsNothing);
  });
}

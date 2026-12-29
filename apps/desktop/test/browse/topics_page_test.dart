import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/browse/topics_page.dart';
import 'package:hg_desktop/src/providers/theme_provider.dart';
import 'package:hg_desktop/src/widgets/common.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo extends HuangguoRepository {
  _FakeRepo(super.fallback, super.edge, super.config);

  @override
  Future<List<TopicItem>> topics() async => const [
    TopicItem(
      id: '1',
      title: '原创爆款专辑',
      slug: 'originals',
      cover: 'https://cdn.test/topic-1.jpg',
      intro: '精选平台最受欢迎的原创短剧作品',
      videoCount: 17,
    ),
    TopicItem(
      id: '2',
      title: '高分短剧专辑',
      slug: 'high-score',
      cover: 'https://cdn.test/topic-2.jpg',
      intro: '高人气高评分短剧合集',
      videoCount: 80,
    ),
  ];
}

Future<void> _setup() async {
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
  GetIt.I.registerSingleton<HuangguoRepository>(
    _FakeRepo(fallback, edge, config),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1280, 900),
}) async {
  tester.view.physicalSize = size;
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
          home: child,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async => await _setup());

  testWidgets('专题精选以横版封面卡片展示，封面位宽大于高且不压扁图片', (tester) async {
    await _pump(tester, const BrowseTopicsPage());

    expect(tester.takeException(), isNull);
    expect(find.text('原创爆款专辑'), findsOneWidget);
    expect(find.text('高分短剧专辑'), findsOneWidget);
    // 不再复用竖版 VideoTile 的 62×84 封面位
    expect(find.byType(VideoTile), findsNothing);

    final covers = find.byType(CoverImage);
    expect(covers, findsNWidgets(2));
    final size = tester.getSize(covers.first);
    expect(size.width, 256);
    expect(size.height, 112);
    expect(size.width / size.height, closeTo(16 / 7, 0.01));

    // 传给缓存解码的只有宽度约束：按原图比例缩放；BoxFit.contain 完整展示不裁切
    final image = tester.widget<CachedNetworkImage>(
      find.descendant(
        of: covers.first,
        matching: find.byType(CachedNetworkImage),
      ),
    );
    expect(image.memCacheWidth, isNotNull);
    expect(image.memCacheHeight, isNull);
    expect(image.fit, BoxFit.contain);
  });

  testWidgets('点击专题卡片选中对应 TopicSelection', (tester) async {
    await _pump(tester, const BrowseTopicsPage());

    await tester.tap(find.text('高分短剧专辑'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final selection = container.read(browseSelectionProvider);
    expect(selection, isA<TopicSelection>());
    expect((selection! as TopicSelection).slug, 'high-score');
  });

  testWidgets('CoverImage 同时传入宽高时只保留一个内存缓存维度，避免压扁', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 62,
            height: 84,
            child: CoverImage(
              url: 'https://cdn.test/a.jpg',
              memCacheWidth: 186,
              memCacheHeight: 252,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.memCacheWidth, 186);
    expect(image.memCacheHeight, isNull);
    expect(image.fit, BoxFit.cover);
  });
}

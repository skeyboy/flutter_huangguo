import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/router/app_router.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 可编排行为的桌面测试仓库：覆盖详情/互动/评论/播放等接口。
class FakeDesktopRepo extends HuangguoRepository {
  FakeDesktopRepo._(
    FallbackClient fallback,
    EdgeClient edge,
    HgRuntimeConfig config,
  ) : super(fallback, edge, config);

  factory FakeDesktopRepo.create(SharedPreferences prefs) {
    final config = HgRuntimeConfig();
    // 真实依赖在 registerDesktopTestDeps 中注入，这里只负责构造父类所需依赖。
    final store = TokenStore(const FlutterSecureStorage(), prefs);
    final endpoints = EndpointResolver(config, store);
    final dio = Dio();
    final crypto = EdgeCrypto(scope: 'public');
    final edge =
        EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
    final fallback = FallbackClient(dio, config, edge, endpoints);
    return FakeDesktopRepo._(fallback, edge, config);
  }

  Future<HomeData> Function()? onHome;
  Future<VideoDetail> Function(String id)? onDetail;
  Future<Paged<VideoCard>> Function(String id, int page, int size)? onRelated;
  Future<Paged<CommentItem>> Function(String videoId, int page, int size)?
      onComments;
  Future<void> Function(String videoId, String content, int? ep, String? reply)?
      onPostComment;
  Future<void> Function(String videoId, bool liked, int? ep)? onSetLike;
  Future<void> Function(String videoId, bool collected, int? ep)? onSetCollect;
  Future<void> Function(String videoId, double score)? onRate;
  Future<Paged<VideoCard>> Function(String uid, int page, int size)?
      onAuthorVideos;
  Future<Paged<VideoCard>> Function(String tag, int page, int size)?
      onVideosByTag;
  Future<Paged<VideoCard>> Function(String q, int page)? onSearch;

  final List<String> calls = <String>[];

  @override
  Future<HomeData> home() =>
      onHome?.call() ?? Future.value(const HomeData());

  @override
  Future<Paged<VideoCard>> recommends(int page) async => Paged<VideoCard>(
        items: const [],
        page: page,
        pages: 1,
        total: 0,
      );

  @override
  Future<Paged<VideoCard>> latest(int page) async => Paged<VideoCard>(
        items: const [],
        page: page,
        pages: 1,
        total: 0,
      );

  @override
  Future<List<RankItem>> ranks(String type) async => const [];

  @override
  Future<List<TopicItem>> topics() async => const [];

  @override
  Future<List<String>> searchHotWords() async => const [];

  @override
  Future<List<String>> searchHotTags() async => const [];

  @override
  Future<VideoDetail> detail(String id) {
    calls.add('detail:$id');
    final fn = onDetail;
    if (fn != null) return fn(id);
    return Future.value(VideoDetail(id: id, title: '详情·$id'));
  }

  @override
  Future<Paged<VideoCard>> related(
    String id,
    int page, {
    int size = 12,
  }) {
    final fn = onRelated;
    if (fn != null) return fn(id, page, size);
    return Future.value(
      Paged<VideoCard>(items: const [], page: page, pages: 1, total: 0),
    );
  }

  @override
  Future<Paged<CommentItem>> comments(
    String videoId,
    int page, {
    int size = 20,
  }) {
    calls.add('comments:$videoId:$page');
    final fn = onComments;
    if (fn != null) return fn(videoId, page, size);
    return Future.value(
      Paged<CommentItem>(items: const [], page: page, pages: 1, total: 0),
    );
  }

  @override
  Future<void> postComment(
    String videoId,
    String content, {
    int? ep,
    String? replyTo,
  }) {
    calls.add('postComment:$videoId:$content');
    final fn = onPostComment;
    if (fn != null) return fn(videoId, content, ep, replyTo);
    return Future.value();
  }

  @override
  Future<void> setLike(String videoId, bool liked, {int? ep}) {
    calls.add('setLike:$videoId:$liked');
    final fn = onSetLike;
    if (fn != null) return fn(videoId, liked, ep);
    return Future.value();
  }

  @override
  Future<void> setCollect(String videoId, bool collected, {int? ep}) {
    calls.add('setCollect:$videoId:$collected');
    final fn = onSetCollect;
    if (fn != null) return fn(videoId, collected, ep);
    return Future.value();
  }

  @override
  Future<void> rate(String videoId, double score) {
    calls.add('rate:$videoId:$score');
    final fn = onRate;
    if (fn != null) return fn(videoId, score);
    return Future.value();
  }

  @override
  Future<Paged<VideoCard>> authorVideos(
    String uid,
    int page, {
    int size = 20,
  }) {
    calls.add('authorVideos:$uid:$page');
    final fn = onAuthorVideos;
    if (fn != null) return fn(uid, page, size);
    return Future.value(
      Paged<VideoCard>(items: const [], page: page, pages: 1, total: 0),
    );
  }

  @override
  Future<Paged<VideoCard>> videosByTag(
    String tag,
    int page, {
    int size = 20,
  }) {
    calls.add('videosByTag:$tag:$page');
    final fn = onVideosByTag;
    if (fn != null) return fn(tag, page, size);
    return Future.value(
      Paged<VideoCard>(items: const [], page: page, pages: 1, total: 0),
    );
  }

  @override
  Future<Paged<VideoCard>> search(String q, int page) {
    calls.add('search:$q:$page');
    final fn = onSearch;
    if (fn != null) return fn(q, page);
    return Future.value(
      Paged<VideoCard>(items: const [], page: page, pages: 1, total: 0),
    );
  }
}

/// 测试注入的桌面端依赖集合。
class DesktopTestDeps {
  DesktopTestDeps({
    required this.repo,
    required this.config,
    required this.store,
    required this.endpoints,
    required this.prefs,
    required this.cache,
  });

  final FakeDesktopRepo repo;
  final HgRuntimeConfig config;
  final TokenStore store;
  final EndpointResolver endpoints;
  final SharedPreferences prefs;
  final CacheService cache;
}

/// 注册桌面端测试常用依赖（含 CacheService / EndpointResolver / TokenStore）。
Future<DesktopTestDeps> registerDesktopTestDeps({
  Map<String, Object> prefsValues = const {},
}) async {
  await GetIt.I.reset();
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final cache = CacheService(prefs);
  final repo = FakeDesktopRepo.create(prefs);

  GetIt.I
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<TokenStore>(store)
    ..registerSingleton<HgRuntimeConfig>(config)
    ..registerSingleton<EndpointResolver>(endpoints)
    ..registerSingleton<CacheService>(cache)
    ..registerSingleton<HuangguoRepository>(repo);

  return DesktopTestDeps(
    repo: repo,
    config: config,
    store: store,
    endpoints: endpoints,
    prefs: prefs,
    cache: cache,
  );
}

/// 用占位页替换真实 PlayerPage，避免 widget 测试初始化 media_kit。
void stubPlayerPage(Widget Function(String id, int ep) builder) {
  PlayerRoute.page = PageInfo(
    PlayerRoute.name,
    builder: (data) {
      final args = data.argsAs<PlayerRouteArgs>();
      return builder(args.id, args.ep);
    },
  );
}

/// 恢复真实 PlayerRoute 页面。
void restorePlayerPage(PageInfo original) {
  PlayerRoute.page = original;
}

/// 常用测试占位播放页。
class StubPlayerPage extends StatelessWidget {
  const StubPlayerPage({required this.id, required this.ep, super.key});

  final String id;
  final int ep;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Text('player:$id:$ep')),
      );
}

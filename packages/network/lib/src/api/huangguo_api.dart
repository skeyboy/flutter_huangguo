import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'huangguo_api.g.dart';

/// 源站明文 REST 接口声明（带 ? 的 GET 可直接返回 JSON，无需加密通道）。
/// dx150 加密调用由 [EdgeClient] 统一处理，不在此声明。
@RestApi()
abstract class HuangguoApi {
  factory HuangguoApi(Dio dio, {String baseUrl}) = _HuangguoApi;

  /// 站点配置（动态覆盖域名/封面加密参数）
  @GET('/api/site/config')
  Future<HttpResponse<dynamic>> siteConfig();

  /// 最近更新
  @GET('/api/home/latest')
  Future<HttpResponse<dynamic>> latest(
    @Query('page') int page,
  );

  /// 分类枚举
  @GET('/api/site/categories/video')
  Future<HttpResponse<dynamic>> categories();

  /// 排序枚举
  @GET('/api/site/sorts/video')
  Future<HttpResponse<dynamic>> sorts();

  /// 分类列表
  @GET('/api/videos/category/{route}')
  Future<HttpResponse<dynamic>> categoryVideos(
    @Path('route') String route,
    @Query('page') int page,
    @Query('size') int size,
  );

  /// 榜单
  @GET('/api/ranks/{type}')
  Future<HttpResponse<dynamic>> ranks(
    @Path('type') String type,
  );

  /// 专题列表
  @GET('/api/topics')
  Future<HttpResponse<dynamic>> topics();

  /// 专题详情
  @GET('/api/topics/{slug}')
  Future<HttpResponse<dynamic>> topicDetail(
    @Path('slug') String slug,
    @Query('page') int page,
  );

  /// 热搜词
  @GET('/api/search/hot')
  Future<HttpResponse<dynamic>> hotWords();

  /// 搜索联想
  @GET('/api/search/suggest')
  Future<HttpResponse<dynamic>> suggest(@Query('q') String q);

  /// 全部视频（含原创筛选）
  @GET('/api/videos')
  Future<HttpResponse<dynamic>> videos(
    @Query('page') int page,
    @Query('size') int size, {
    @Query('is_original') int? isOriginal,
    @Query('sort') String? sort,
  });

  /// 详情
  @GET('/api/videos/{id}')
  Future<HttpResponse<dynamic>> detail(@Path('id') String id);

  /// 相关推荐
  @GET('/api/videos/{id}/related')
  Future<HttpResponse<dynamic>> related(
    @Path('id') String id,
    @Query('page') int page,
  );

  /// 评论列表
  @GET('/api/videos/{id}/comments')
  Future<HttpResponse<dynamic>> comments(
    @Path('id') String id,
    @Query('page') int page,
    @Query('size') int size,
  );

  /// 吃瓜图文
  @GET('/api/posts')
  Future<HttpResponse<dynamic>> posts(
    @Query('cate') String cate,
    @Query('page') int page,
    @Query('size') int size,
  );
}

/// Worker 代理兜底接口（自建 Cloudflare Worker）
@RestApi()
abstract class WorkerApi {
  factory WorkerApi(Dio dio, {String baseUrl}) = _WorkerApi;

  @GET('/api/all')
  Future<HttpResponse<dynamic>> all();

  @GET('/api/category/{tid}')
  Future<HttpResponse<dynamic>> category(
    @Path('tid') String tid,
    @Query('page') int page,
    @Query('size') int size,
    @Query('sort') String sort,
  );

  @GET('/api/ranks/{type}')
  Future<HttpResponse<dynamic>> ranks(
    @Path('type') String type,
    @Query('page') int page,
    @Query('size') int size,
  );

  @GET('/api/search/{keyword}')
  Future<HttpResponse<dynamic>> search(
    @Path('keyword') String keyword,
    @Query('page') int page,
    @Query('size') int size,
  );

  @GET('/api/detail/{id}')
  Future<HttpResponse<dynamic>> detail(@Path('id') String id);

  /// 播放解析（返回 m3u8 原始地址 + preferDirect/proxy）
  @GET('/api/play')
  Future<HttpResponse<dynamic>> play(
    @Query('url') String url,
    @Query('ep') int ep,
  );
}

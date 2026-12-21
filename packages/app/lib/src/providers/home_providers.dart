import 'package:get_it/get_it.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_providers.g.dart';

/// 通过 getIt 获取 Repository（依赖注入桥接）
HuangguoRepository _repo() => GetIt.I<HuangguoRepository>();

/// 首页聚合数据
@riverpod
Future<HomeData> homeData(Ref ref) async {
  final repo = _repo();
  // 站点配置拉取不阻塞首页（超时仅影响动态域名覆盖，用默认值兜底）
  repo.applySiteConfig().catchError((_) {});
  return repo.home();
}

/// 最近更新（分页）
@riverpod
Future<Paged<VideoCard>> latestList(Ref ref, int page) async {
  return _repo().latest(page);
}

/// 精选推荐（分页）
@riverpod
Future<Paged<VideoCard>> recommendList(Ref ref, int page) async {
  return _repo().recommends(page);
}

/// 按分类 id 分页（首页分类推荐区块的更多页）
@riverpod
Future<Paged<VideoCard>> cateVideoList(Ref ref, String cateId, int page) async {
  return _repo().videosByCate(cateId, page);
}

/// 分类枚举
@riverpod
Future<List<CategoryItem>> categories(Ref ref) async {
  return _repo().categories();
}

/// 榜单
@riverpod
Future<List<RankItem>> rankList(Ref ref, String type) async {
  return _repo().ranks(type);
}

/// 专题列表
@riverpod
Future<List<TopicItem>> topicList(Ref ref) async {
  return _repo().topics();
}

/// 分类视频（分页）
@riverpod
Future<Paged<VideoCard>> categoryList(Ref ref, String route, int page) async {
  return _repo().categoryVideos(route, page);
}

/// 搜索（分页）
@riverpod
Future<Paged<VideoCard>> searchResult(Ref ref, String keyword, int page) async {
  if (keyword.trim().isEmpty) {
    return const Paged(items: [], page: 1, pages: 1, total: 0);
  }
  return _repo().search(keyword, page);
}

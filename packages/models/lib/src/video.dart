import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';

part 'video.freezed.dart';
part 'video.g.dart';

/// 接口 duration 有时是数字有时是字符串数字，统一转 int
int? _durationFromJson(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

dynamic _durationToJson(int? v) => v;

/// 视频卡片（列表项 / 搜索结果 / 首页 row）
@freezed
abstract class VideoCard with _$VideoCard {
  const factory VideoCard({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    @JsonKey(name: 'title') required String title,
    @JsonKey(name: 'cover', defaultValue: '') String? cover,
    @JsonKey(name: 'image') String? image,
    @JsonKey(name: 'desc') String? desc,
    @JsonKey(name: 'description') String? description,
    @JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0)
    double? score,
    @JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) int? hot,
    @JsonKey(name: 'like_count') int? likes,
    @JsonKey(name: 'collect_count') int? favorites,
    @JsonKey(name: 'comment_count') int? comments,
    @JsonKey(name: 'episode_count', defaultValue: 0) int? episodeCount,
    @JsonKey(name: 'is_finished', defaultValue: false) bool? isFinished,
    @JsonKey(
      name: 'duration',
      fromJson: _durationFromJson,
      toJson: _durationToJson,
    )
    int? durationSec,
    @JsonKey(
      name: 'tags',
      fromJson: stringListFromJson,
      defaultValue: <String>[],
    )
    List<String>? tags,
    @JsonKey(name: 'badge') String? badge,
    @JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false)
    bool? isHot,
    @JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'play_at') String? updatedAt,
    @JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,
    @JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,
    @JsonKey(name: 'author_avatar', fromJson: stringFromJson)
    String? authorAvatar,
  }) = _VideoCard;

  factory VideoCard.fromJson(Map<String, dynamic> json) =>
      _$VideoCardFromJson(json);
}

/// 首图横幅（image 为横版图，video_id 才是作品 id）
@freezed
abstract class HomeBanner with _$HomeBanner {
  const factory HomeBanner({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    @JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,
    @JsonKey(name: 'title') required String title,
    @JsonKey(name: 'image') String? image,
    @JsonKey(name: 'score', fromJson: doubleFromJson) double? score,
    @JsonKey(name: 'desc') String? desc,
  }) = _HomeBanner;

  factory HomeBanner.fromJson(Map<String, dynamic> json) =>
      _$HomeBannerFromJson(json);
}

/// 首页分类推荐分区
@freezed
abstract class CateRec with _$CateRec {
  const factory CateRec({
    @JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,
    @JsonKey(name: 'cate_name') String? cateName,
    @JsonKey(name: 'videos', defaultValue: <VideoCard>[])
    List<VideoCard>? videos,
  }) = _CateRec;

  factory CateRec.fromJson(Map<String, dynamic> json) =>
      _$CateRecFromJson(json);
}

/// 专题精简卡片
@freezed
abstract class TopicLite with _$TopicLite {
  const factory TopicLite({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    required String title,
    String? slug,
    String? cover,
    String? intro,
    @JsonKey(name: 'video_count', fromJson: intFromJson) int? videoCount,
  }) = _TopicLite;

  factory TopicLite.fromJson(Map<String, dynamic> json) =>
      _$TopicLiteFromJson(json);
}

/// 首页聚合数据
@freezed
abstract class HomeData with _$HomeData {
  const factory HomeData({
    @JsonKey(name: 'banners', defaultValue: <HomeBanner>[])
    List<HomeBanner>? banners,
    @JsonKey(name: 'featured', defaultValue: <VideoCard>[])
    List<VideoCard>? featured,
    @JsonKey(name: 'latest', defaultValue: <VideoCard>[])
    List<VideoCard>? latest,
    @JsonKey(name: 'cate_rec', defaultValue: <CateRec>[])
    List<CateRec>? cateRec,
    @JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[])
    List<TopicLite>? topicRec,
    @JsonKey(name: 'original', defaultValue: <VideoCard>[])
    List<VideoCard>? original,
    @JsonKey(name: 'hot', defaultValue: <VideoCard>[]) List<VideoCard>? hot,
  }) = _HomeData;

  factory HomeData.fromJson(Map<String, dynamic> json) =>
      _$HomeDataFromJson(json);
}

/// 分类项
@freezed
abstract class CategoryItem with _$CategoryItem {
  const factory CategoryItem({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    required String name,
    required String route,
  }) = _CategoryItem;

  factory CategoryItem.fromJson(Map<String, dynamic> json) =>
      _$CategoryItemFromJson(json);
}

/// 排序项（`/api/site/sorts/video`）
///
/// 兼容 `{name, route}`、`{n, v}`（Worker）、`{label, value}`、
/// `{title, slug}`、`{sort_name, sort_route}` 等别名。
@freezed
abstract class SortItem with _$SortItem {
  const factory SortItem({
    @JsonKey(fromJson: requiredStringFromJson, defaultValue: '')
    required String name,
    @JsonKey(fromJson: requiredStringFromJson, defaultValue: '')
    required String route,
    @JsonKey(fromJson: stringFromJson) String? id,
    @JsonKey(fromJson: stringFromJson) String? label,
    @JsonKey(fromJson: stringFromJson) String? value,
    @JsonKey(fromJson: intFromJson) int? order,
  }) = _SortItem;

  factory SortItem.fromJson(Map<String, dynamic> json) =>
      _$SortItemFromJson(_normalize(json));

  static Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);
    out['name'] ??=
        json['n'] ??
        json['label'] ??
        json['title'] ??
        json['sort_name'] ??
        json['text'] ??
        json['name'];
    out['route'] ??=
        json['v'] ??
        json['value'] ??
        json['slug'] ??
        json['key'] ??
        json['sort_route'] ??
        json['route'] ??
        json['id'];
    out['label'] ??= out['name'];
    out['value'] ??= out['route'];
    out['order'] ??= json['sort'] ?? json['sort_order'] ?? json['order'];
    return out;
  }
}

/// 榜单条目
@freezed
abstract class RankItem with _$RankItem {
  const factory RankItem({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) required int rank,
    @JsonKey(name: 'video_id', fromJson: requiredStringFromJson)
    required String videoId,
    required String title,
    String? cover,
    @JsonKey(name: 'cate_name') String? cateName,
    @JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,
    @JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,
    @JsonKey(fromJson: doubleFromJson) double? score,
    @JsonKey(fromJson: stringListFromJson) List<String>? tags,
    @JsonKey(name: 'metric_label') String? metricLabel,
    @JsonKey(name: 'metric_value') num? metricValue,
  }) = _RankItem;

  factory RankItem.fromJson(Map<String, dynamic> json) =>
      _$RankItemFromJson(json);
}

/// 分集
@freezed
abstract class EpisodeItem with _$EpisodeItem {
  const EpisodeItem._();

  const factory EpisodeItem({
    @JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0)
    required int epNum,
    String? title,
    @JsonKey(
      name: 'duration',
      fromJson: _durationFromJson,
      toJson: _durationToJson,
    )
    int? durationSec,
    @JsonKey(name: 'status', fromJson: intFromJson) int? status,
  }) = _EpisodeItem;

  factory EpisodeItem.fromJson(Map<String, dynamic> json) =>
      _$EpisodeItemFromJson(json);

  /// status !== 1 视为锁定
  bool get locked => status != null && status != 1;
}

/// 详情
@freezed
abstract class VideoDetail with _$VideoDetail {
  const factory VideoDetail({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    required String title,
    String? description,
    String? cover,
    @JsonKey(fromJson: doubleFromJson) double? score,
    @JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,
    @JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,
    @JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,
    @JsonKey(fromJson: stringListFromJson) List<String>? tags,
    @JsonKey(fromJson: intFromJson) int? hot,
    @JsonKey(fromJson: intFromJson) int? like,
    @JsonKey(fromJson: intFromJson) int? collect,
    @JsonKey(name: 'comment_count', fromJson: intFromJson) int? commentCount,
    @JsonKey(fromJson: boolFromJson) bool? liked,
    @JsonKey(fromJson: boolFromJson) bool? collected,
    @JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,
    @JsonKey(name: 'author_name') String? authorName,
    @JsonKey(name: 'author_avatar', fromJson: stringFromJson)
    String? authorAvatar,
    @JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[])
    List<EpisodeItem>? episodes,
  }) = _VideoDetail;

  factory VideoDetail.fromJson(Map<String, dynamic> json) =>
      _$VideoDetailFromJson(_normalizeVideoDetailJson(json));
}

/// 站点详情接口把作者/计数/互动状态放在嵌套对象里：
/// `author: {id, name, avatar}`、`counts: {like, collect, comment, hot}`、
/// `interaction: {liked, collected}`。这里展平成顶层字段，兼容旧版扁平字段。
Map<String, dynamic> _normalizeVideoDetailJson(Map<String, dynamic> json) {
  final out = Map<String, dynamic>.from(json);
  final author = json['author'];
  if (author is Map) {
    final a = Map<String, dynamic>.from(author);
    out['author_id'] ??= intFromJson(a['id'] ?? a['author_id']);
    out['author_name'] ??=
        stringFromJson(a['name']) ?? stringFromJson(a['nickname']);
    out['author_avatar'] ??= stringFromJson(a['avatar']);
  }
  final counts = json['counts'];
  if (counts is Map) {
    final c = Map<String, dynamic>.from(counts);
    out['like'] ??= intFromJson(c['like']);
    out['collect'] ??= intFromJson(c['collect']);
    out['hot'] ??= intFromJson(c['hot']);
    out['comment_count'] ??= intFromJson(c['comment']);
  }
  final interaction = json['interaction'];
  if (interaction is Map) {
    final i = Map<String, dynamic>.from(interaction);
    out['liked'] ??= boolFromJson(i['liked']);
    out['collected'] ??= boolFromJson(i['collected']);
  }
  // 详情接口可能不直接返回 cate_id：优先取 cate_id / category_id，
  // 其次回退到面包屑首项分类名（`breadcrumb: [{name, url}]`）。
  out['cate_id'] ??= stringFromJson(json['cate_id'] ?? json['category_id']);
  if (out['cate_id'] == null) {
    final breadcrumb = json['breadcrumb'];
    if (breadcrumb is List && breadcrumb.isNotEmpty) {
      final first = breadcrumb.first;
      if (first is Map) {
        out['cate_id'] ??= stringFromJson(first['name'] ?? first['title']);
      }
    }
  }
  return out;
}

/// 播放信息（data.streams.main）
@freezed
abstract class PlaybackInfo with _$PlaybackInfo {
  const factory PlaybackInfo({
    required String url,
    @JsonKey(name: 'expires_at') int? expiresAt,
    @JsonKey(name: 'timestamp') int? timestamp,
    @JsonKey(name: 'manifest_method') String? manifestMethod,
    String? hevc,
    @JsonKey(name: 'cdn') Map<String, dynamic>? cdn,
  }) = _PlaybackInfo;

  factory PlaybackInfo.fromJson(Map<String, dynamic> json) =>
      _$PlaybackInfoFromJson(json);
}

/// 分页结果（泛型无法直接 freezed，用手写通用封装）
class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.pages,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int pages;
  final int total;

  bool get hasNext => page < pages;

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemDecoder,
  ) {
    final inner = json['data'];
    final data = inner is Map ? Map<String, dynamic>.from(inner) : json;
    final rawPagination = data['pagination'] ?? data['page_info'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : <String, dynamic>{};
    final rawItems =
        data['items'] ??
        data['list'] ??
        data['data'] ??
        data['records'] ??
        data['rows'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(itemDecoder).toList()
        : <T>[];
    final page =
        intFromJson(
          pagination['page'] ??
              pagination['current_page'] ??
              data['page'] ??
              data['current_page'],
        ) ??
        1;
    final total =
        intFromJson(
          pagination['total'] ??
              pagination['total_count'] ??
              data['total'] ??
              data['count'],
        ) ??
        0;
    final size =
        intFromJson(
          pagination['size'] ??
              pagination['per_page'] ??
              pagination['page_size'] ??
              data['size'] ??
              data['per_page'],
        ) ??
        (items.isEmpty ? 20 : items.length);
    final pages =
        intFromJson(
          pagination['pages'] ??
              pagination['total_pages'] ??
              pagination['last_page'] ??
              data['pages'] ??
              data['total_pages'],
        ) ??
        (total > 0 && size > 0 ? (total + size - 1) ~/ size : 1);
    return PageResult(items: items, page: page, pages: pages, total: total);
  }
}

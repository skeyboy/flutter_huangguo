// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VideoCard _$VideoCardFromJson(Map<String, dynamic> json) => _VideoCard(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  cover: json['cover'] as String? ?? '',
  image: json['image'] as String?,
  desc: json['desc'] as String?,
  description: json['description'] as String?,
  score: json['score'] == null ? 0.0 : doubleFromJson(json['score']),
  hot: json['hot'] == null ? 0 : intFromJson(json['hot']),
  likes: (json['like_count'] as num?)?.toInt(),
  favorites: (json['collect_count'] as num?)?.toInt(),
  comments: (json['comment_count'] as num?)?.toInt(),
  episodeCount: (json['episode_count'] as num?)?.toInt() ?? 0,
  isFinished: json['is_finished'] as bool? ?? false,
  durationSec: _durationFromJson(json['duration']),
  tags: json['tags'] == null ? [] : stringListFromJson(json['tags']),
  badge: json['badge'] as String?,
  isHot: json['is_hot'] == null ? false : boolFromJson(json['is_hot']),
  cateId: stringFromJson(json['cate_id']),
  createdAt: json['created_at'] as String?,
  updatedAt: json['play_at'] as String?,
  authorId: intFromJson(json['author_id']),
  authorName: stringFromJson(json['author_name']),
  authorAvatar: stringFromJson(json['author_avatar']),
);

Map<String, dynamic> _$VideoCardToJson(_VideoCard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'cover': instance.cover,
      'image': instance.image,
      'desc': instance.desc,
      'description': instance.description,
      'score': instance.score,
      'hot': instance.hot,
      'like_count': instance.likes,
      'collect_count': instance.favorites,
      'comment_count': instance.comments,
      'episode_count': instance.episodeCount,
      'is_finished': instance.isFinished,
      'duration': _durationToJson(instance.durationSec),
      'tags': instance.tags,
      'badge': instance.badge,
      'is_hot': instance.isHot,
      'cate_id': instance.cateId,
      'created_at': instance.createdAt,
      'play_at': instance.updatedAt,
      'author_id': instance.authorId,
      'author_name': instance.authorName,
      'author_avatar': instance.authorAvatar,
    };

_HomeBanner _$HomeBannerFromJson(Map<String, dynamic> json) => _HomeBanner(
  id: requiredStringFromJson(json['id']),
  videoId: stringFromJson(json['video_id']),
  title: json['title'] as String,
  image: json['image'] as String?,
  score: doubleFromJson(json['score']),
  desc: json['desc'] as String?,
);

Map<String, dynamic> _$HomeBannerToJson(_HomeBanner instance) =>
    <String, dynamic>{
      'id': instance.id,
      'video_id': instance.videoId,
      'title': instance.title,
      'image': instance.image,
      'score': instance.score,
      'desc': instance.desc,
    };

_CateRec _$CateRecFromJson(Map<String, dynamic> json) => _CateRec(
  cateId: stringFromJson(json['cate_id']),
  cateName: json['cate_name'] as String?,
  videos:
      (json['videos'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$CateRecToJson(_CateRec instance) => <String, dynamic>{
  'cate_id': instance.cateId,
  'cate_name': instance.cateName,
  'videos': instance.videos,
};

_TopicLite _$TopicLiteFromJson(Map<String, dynamic> json) => _TopicLite(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  slug: json['slug'] as String?,
  cover: json['cover'] as String?,
  intro: json['intro'] as String?,
  videoCount: intFromJson(json['video_count']),
);

Map<String, dynamic> _$TopicLiteToJson(_TopicLite instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'slug': instance.slug,
      'cover': instance.cover,
      'intro': instance.intro,
      'video_count': instance.videoCount,
    };

_HomeData _$HomeDataFromJson(Map<String, dynamic> json) => _HomeData(
  banners:
      (json['banners'] as List<dynamic>?)
          ?.map((e) => HomeBanner.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  featured:
      (json['featured'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  latest:
      (json['latest'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  cateRec:
      (json['cate_rec'] as List<dynamic>?)
          ?.map((e) => CateRec.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  topicRec:
      (json['topic_rec'] as List<dynamic>?)
          ?.map((e) => TopicLite.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  original:
      (json['original'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  hot:
      (json['hot'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$HomeDataToJson(_HomeData instance) => <String, dynamic>{
  'banners': instance.banners,
  'featured': instance.featured,
  'latest': instance.latest,
  'cate_rec': instance.cateRec,
  'topic_rec': instance.topicRec,
  'original': instance.original,
  'hot': instance.hot,
};

_CategoryItem _$CategoryItemFromJson(Map<String, dynamic> json) =>
    _CategoryItem(
      id: requiredStringFromJson(json['id']),
      name: json['name'] as String,
      route: json['route'] as String,
    );

Map<String, dynamic> _$CategoryItemToJson(_CategoryItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'route': instance.route,
    };

_SortItem _$SortItemFromJson(Map<String, dynamic> json) => _SortItem(
  name: json['name'] == null ? '' : requiredStringFromJson(json['name']),
  route: json['route'] == null ? '' : requiredStringFromJson(json['route']),
  id: stringFromJson(json['id']),
  label: stringFromJson(json['label']),
  value: stringFromJson(json['value']),
  order: intFromJson(json['order']),
);

Map<String, dynamic> _$SortItemToJson(_SortItem instance) => <String, dynamic>{
  'name': instance.name,
  'route': instance.route,
  'id': instance.id,
  'label': instance.label,
  'value': instance.value,
  'order': instance.order,
};

_RankItem _$RankItemFromJson(Map<String, dynamic> json) => _RankItem(
  rank: json['rank'] == null ? 0 : intFromJson(json['rank']) ?? 0,
  videoId: requiredStringFromJson(json['video_id']),
  title: json['title'] as String,
  cover: json['cover'] as String?,
  cateName: json['cate_name'] as String?,
  episodeCount: intFromJson(json['episode_count']),
  isFinished: boolFromJson(json['is_finished']),
  score: doubleFromJson(json['score']),
  tags: stringListFromJson(json['tags']),
  metricLabel: json['metric_label'] as String?,
  metricValue: json['metric_value'] as num?,
);

Map<String, dynamic> _$RankItemToJson(_RankItem instance) => <String, dynamic>{
  'rank': instance.rank,
  'video_id': instance.videoId,
  'title': instance.title,
  'cover': instance.cover,
  'cate_name': instance.cateName,
  'episode_count': instance.episodeCount,
  'is_finished': instance.isFinished,
  'score': instance.score,
  'tags': instance.tags,
  'metric_label': instance.metricLabel,
  'metric_value': instance.metricValue,
};

_EpisodeItem _$EpisodeItemFromJson(Map<String, dynamic> json) => _EpisodeItem(
  epNum: json['ep_num'] == null ? 0 : intFromJson(json['ep_num']) ?? 0,
  title: json['title'] as String?,
  durationSec: _durationFromJson(json['duration']),
  status: intFromJson(json['status']),
);

Map<String, dynamic> _$EpisodeItemToJson(_EpisodeItem instance) =>
    <String, dynamic>{
      'ep_num': instance.epNum,
      'title': instance.title,
      'duration': _durationToJson(instance.durationSec),
      'status': instance.status,
    };

_VideoDetail _$VideoDetailFromJson(Map<String, dynamic> json) => _VideoDetail(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  description: json['description'] as String?,
  cover: json['cover'] as String?,
  score: doubleFromJson(json['score']),
  episodeCount: intFromJson(json['episode_count']),
  isFinished: boolFromJson(json['is_finished']),
  tags: stringListFromJson(json['tags']),
  hot: intFromJson(json['hot']),
  like: intFromJson(json['like']),
  collect: intFromJson(json['collect']),
  commentCount: intFromJson(json['comment_count']),
  liked: boolFromJson(json['liked']),
  collected: boolFromJson(json['collected']),
  authorId: intFromJson(json['author_id']),
  authorName: json['author_name'] as String?,
  authorAvatar: stringFromJson(json['author_avatar']),
  episodes:
      (json['episodes'] as List<dynamic>?)
          ?.map((e) => EpisodeItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$VideoDetailToJson(_VideoDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'cover': instance.cover,
      'score': instance.score,
      'episode_count': instance.episodeCount,
      'is_finished': instance.isFinished,
      'tags': instance.tags,
      'hot': instance.hot,
      'like': instance.like,
      'collect': instance.collect,
      'comment_count': instance.commentCount,
      'liked': instance.liked,
      'collected': instance.collected,
      'author_id': instance.authorId,
      'author_name': instance.authorName,
      'author_avatar': instance.authorAvatar,
      'episodes': instance.episodes,
    };

_PlaybackInfo _$PlaybackInfoFromJson(Map<String, dynamic> json) =>
    _PlaybackInfo(
      url: json['url'] as String,
      expiresAt: (json['expires_at'] as num?)?.toInt(),
      timestamp: (json['timestamp'] as num?)?.toInt(),
      manifestMethod: json['manifest_method'] as String?,
      hevc: json['hevc'] as String?,
      cdn: json['cdn'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$PlaybackInfoToJson(_PlaybackInfo instance) =>
    <String, dynamic>{
      'url': instance.url,
      'expires_at': instance.expiresAt,
      'timestamp': instance.timestamp,
      'manifest_method': instance.manifestMethod,
      'hevc': instance.hevc,
      'cdn': instance.cdn,
    };

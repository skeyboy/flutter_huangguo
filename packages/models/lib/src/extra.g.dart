// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TopicDetail _$TopicDetailFromJson(Map<String, dynamic> json) => _TopicDetail(
  topic: TopicItem.fromJson(json['topic'] as Map<String, dynamic>),
  videos:
      (json['videos'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  page: (json['page'] as num?)?.toInt() ?? 1,
  pages: (json['pages'] as num?)?.toInt() ?? 1,
  total: (json['total'] as num?)?.toInt() ?? 0,
  related:
      (json['related'] as List<dynamic>?)
          ?.map((e) => TopicItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$TopicDetailToJson(_TopicDetail instance) =>
    <String, dynamic>{
      'topic': instance.topic,
      'videos': instance.videos,
      'page': instance.page,
      'pages': instance.pages,
      'total': instance.total,
      'related': instance.related,
    };

_TopicItem _$TopicItemFromJson(Map<String, dynamic> json) => _TopicItem(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  slug: json['slug'] as String?,
  cover: json['cover'] as String?,
  intro: json['intro'] as String?,
  videoCount: (json['video_count'] as num?)?.toInt(),
);

Map<String, dynamic> _$TopicItemToJson(_TopicItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'slug': instance.slug,
      'cover': instance.cover,
      'intro': instance.intro,
      'video_count': instance.videoCount,
    };

_PostCard _$PostCardFromJson(Map<String, dynamic> json) => _PostCard(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  cover: json['cover'] as String?,
  hot: (json['hot'] as num?)?.toInt(),
  tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
  createdAt: json['created_at'] as String?,
);

Map<String, dynamic> _$PostCardToJson(_PostCard instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'cover': instance.cover,
  'hot': instance.hot,
  'tags': instance.tags,
  'created_at': instance.createdAt,
};

_PostDetail _$PostDetailFromJson(Map<String, dynamic> json) => _PostDetail(
  id: requiredStringFromJson(json['id']),
  title: json['title'] as String,
  cover: json['cover'] as String?,
  content: json['content'] as String?,
  hot: (json['hot'] as num?)?.toInt(),
  like: (json['like'] as num?)?.toInt(),
  collect: (json['collect'] as num?)?.toInt(),
  tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
  authorId: (json['author_id'] as num?)?.toInt(),
  authorName: json['author_name'] as String?,
  authorAvatar: json['author_avatar'] as String?,
  liked: json['liked'] as bool?,
  collected: json['collected'] as bool?,
  authorFollowing: json['author_following'] as bool?,
);

Map<String, dynamic> _$PostDetailToJson(_PostDetail instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'cover': instance.cover,
      'content': instance.content,
      'hot': instance.hot,
      'like': instance.like,
      'collect': instance.collect,
      'tags': instance.tags,
      'author_id': instance.authorId,
      'author_name': instance.authorName,
      'author_avatar': instance.authorAvatar,
      'liked': instance.liked,
      'collected': instance.collected,
      'author_following': instance.authorFollowing,
    };

_AuthorProfile _$AuthorProfileFromJson(Map<String, dynamic> json) =>
    _AuthorProfile(
      id: (json['id'] as num).toInt(),
      nickname: json['nickname'] as String?,
      avatar: json['avatar'] as String?,
      avatarColor: json['avatar_color'] as String?,
      sign: json['sign'] as String?,
      desc: json['desc'] as String?,
      followers: (json['followers'] as num?)?.toInt(),
      following: (json['following'] as num?)?.toInt(),
      likeCount: (json['like_count'] as num?)?.toInt(),
      videoCount: (json['video_count'] as num?)?.toInt(),
      postCount: (json['post_count'] as num?)?.toInt(),
      isFollowing: json['is_following'] as bool?,
    );

Map<String, dynamic> _$AuthorProfileToJson(_AuthorProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'sign': instance.sign,
      'desc': instance.desc,
      'followers': instance.followers,
      'following': instance.following,
      'like_count': instance.likeCount,
      'video_count': instance.videoCount,
      'post_count': instance.postCount,
      'is_following': instance.isFollowing,
    };

_HistoryItem _$HistoryItemFromJson(Map<String, dynamic> json) => _HistoryItem(
  id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
  videoId: stringFromJson(json['video_id']),
  title: json['title'] as String?,
  cover: json['cover'] as String?,
  lastEp: (json['last_ep'] as num?)?.toInt(),
  categoryName: json['category_name'] as String?,
  updatedAt: json['updated_at'] as String?,
);

Map<String, dynamic> _$HistoryItemToJson(_HistoryItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'video_id': instance.videoId,
      'title': instance.title,
      'cover': instance.cover,
      'last_ep': instance.lastEp,
      'category_name': instance.categoryName,
      'updated_at': instance.updatedAt,
    };

_CommentItem _$CommentItemFromJson(Map<String, dynamic> json) => _CommentItem(
  id: (json['id'] as num).toInt(),
  text: json['text'] as String?,
  userName: json['user_name'] as String?,
  avatar: json['avatar'] as String?,
  createdAt: json['created_at'] as String?,
  likes: (json['likes'] as num?)?.toInt(),
);

Map<String, dynamic> _$CommentItemToJson(_CommentItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'user_name': instance.userName,
      'avatar': instance.avatar,
      'created_at': instance.createdAt,
      'likes': instance.likes,
    };

_FollowUser _$FollowUserFromJson(Map<String, dynamic> json) => _FollowUser(
  id: (json['id'] as num).toInt(),
  nickname: json['nickname'] as String?,
  avatar: json['avatar'] as String?,
  avatarColor: json['avatar_color'] as String?,
  sign: json['sign'] as String?,
);

Map<String, dynamic> _$FollowUserToJson(_FollowUser instance) =>
    <String, dynamic>{
      'id': instance.id,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'sign': instance.sign,
    };

_MessageItem _$MessageItemFromJson(Map<String, dynamic> json) => _MessageItem(
  id: (json['id'] as num).toInt(),
  title: json['title'] as String?,
  content: json['content'] as String?,
  createdAt: json['created_at'] as String?,
  read: json['read'] as bool?,
);

Map<String, dynamic> _$MessageItemToJson(_MessageItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'content': instance.content,
      'created_at': instance.createdAt,
      'read': instance.read,
    };

_SuggestResult _$SuggestResultFromJson(
  Map<String, dynamic> json,
) => _SuggestResult(
  words:
      (json['words'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
  content:
      (json['content'] as List<dynamic>?)
          ?.map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$SuggestResultToJson(_SuggestResult instance) =>
    <String, dynamic>{
      'words': instance.words,
      'tags': instance.tags,
      'content': instance.content,
    };

_SiteConfig _$SiteConfigFromJson(Map<String, dynamic> json) => _SiteConfig(
  siteName: json['site_name'] as String?,
  logo: json['logo'] as String?,
  cdnHost: json['cdn_host'] as String?,
  apiBase: json['api_base'] as String?,
  coverKey: json['cover_key'] as String?,
  coverIv: json['cover_iv'] as String?,
);

Map<String, dynamic> _$SiteConfigToJson(_SiteConfig instance) =>
    <String, dynamic>{
      'site_name': instance.siteName,
      'logo': instance.logo,
      'cdn_host': instance.cdnHost,
      'api_base': instance.apiBase,
      'cover_key': instance.coverKey,
      'cover_iv': instance.coverIv,
    };

_UserCounts _$UserCountsFromJson(Map<String, dynamic> json) => _UserCounts(
  like: json['like'] == null ? 0 : intFromJson(json['like']),
  collect: json['collect'] == null ? 0 : intFromJson(json['collect']),
  following: json['following'] == null ? 0 : intFromJson(json['following']),
  history: json['history'] == null ? 0 : intFromJson(json['history']),
);

Map<String, dynamic> _$UserCountsToJson(_UserCounts instance) =>
    <String, dynamic>{
      'like': instance.like,
      'collect': instance.collect,
      'following': instance.following,
      'history': instance.history,
    };

_UserInteractions _$UserInteractionsFromJson(Map<String, dynamic> json) =>
    _UserInteractions(
      favoriteVideoIds: intListFromJson(json['favorite_video_ids']),
      likeVideoIds: intListFromJson(json['like_video_ids']),
      followUserIds: intListFromJson(json['follow_user_ids']),
    );

Map<String, dynamic> _$UserInteractionsToJson(_UserInteractions instance) =>
    <String, dynamic>{
      'favorite_video_ids': instance.favoriteVideoIds,
      'like_video_ids': instance.likeVideoIds,
      'follow_user_ids': instance.followUserIds,
    };

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
  username: json['username'] as String?,
  nickname: json['nickname'] as String?,
  avatar: json['avatar'] as String?,
  avatarColor: json['avatar_color'] as String?,
  sign: json['sign'] as String?,
  desc: json['desc'] as String?,
  phone: json['phone'] as String?,
  counts: json['counts'] == null
      ? null
      : UserCounts.fromJson(json['counts'] as Map<String, dynamic>),
  interactions: json['interactions'] == null
      ? null
      : UserInteractions.fromJson(json['interactions'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserProfileToJson(_UserProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'username': instance.username,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'sign': instance.sign,
      'desc': instance.desc,
      'phone': instance.phone,
      'counts': instance.counts,
      'interactions': instance.interactions,
    };

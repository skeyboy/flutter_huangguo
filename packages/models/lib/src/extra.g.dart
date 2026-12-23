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
  slug: stringFromJson(json['slug']),
  cover: stringFromJson(json['cover']),
  intro: stringFromJson(json['intro']),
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
  cover: stringFromJson(json['cover']),
  hot: (json['hot'] as num?)?.toInt(),
  tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
  createdAt: stringFromJson(json['created_at']),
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
  cover: stringFromJson(json['cover']),
  content: stringFromJson(json['content']),
  hot: (json['hot'] as num?)?.toInt(),
  like: (json['like'] as num?)?.toInt(),
  collect: (json['collect'] as num?)?.toInt(),
  tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
  authorId: (json['author_id'] as num?)?.toInt(),
  authorName: stringFromJson(json['author_name']),
  authorAvatar: stringFromJson(json['author_avatar']),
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
      id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
      username: stringFromJson(json['username']),
      nickname: stringFromJson(json['nickname']),
      avatar: stringFromJson(json['avatar']),
      avatarColor: stringFromJson(json['avatar_color']),
      sign: stringFromJson(json['sign']),
      desc: stringFromJson(json['desc']),
      followers: (json['followers'] as num?)?.toInt(),
      followersCount: (json['followers_count'] as num?)?.toInt(),
      fans: (json['fans'] as num?)?.toInt(),
      following: (json['following'] as num?)?.toInt(),
      followingCount: (json['following_count'] as num?)?.toInt(),
      likeCount: (json['like_count'] as num?)?.toInt(),
      collectCount: (json['collect_count'] as num?)?.toInt(),
      viewCount: (json['view_count'] as num?)?.toInt(),
      videoCount: (json['video_count'] as num?)?.toInt(),
      postCount: (json['post_count'] as num?)?.toInt(),
      isFollowing: boolFromJson(json['is_following']),
      createdAt: stringFromJson(json['created_at']),
    );

Map<String, dynamic> _$AuthorProfileToJson(_AuthorProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'username': instance.username,
      'nickname': instance.nickname,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'sign': instance.sign,
      'desc': instance.desc,
      'followers': instance.followers,
      'followers_count': instance.followersCount,
      'fans': instance.fans,
      'following': instance.following,
      'following_count': instance.followingCount,
      'like_count': instance.likeCount,
      'collect_count': instance.collectCount,
      'view_count': instance.viewCount,
      'video_count': instance.videoCount,
      'post_count': instance.postCount,
      'is_following': instance.isFollowing,
      'created_at': instance.createdAt,
    };

_AuthorStats _$AuthorStatsFromJson(Map<String, dynamic> json) => _AuthorStats(
  userId: json['user_id'] == null ? 0 : intFromJson(json['user_id']) ?? 0,
  videoCount: json['video_count'] == null
      ? 0
      : intFromJson(json['video_count']),
  postCount: json['post_count'] == null ? 0 : intFromJson(json['post_count']),
  followers: json['followers'] == null ? 0 : intFromJson(json['followers']),
  following: json['following'] == null ? 0 : intFromJson(json['following']),
  likeCount: json['like_count'] == null ? 0 : intFromJson(json['like_count']),
  collectCount: json['collect_count'] == null
      ? 0
      : intFromJson(json['collect_count']),
  viewCount: json['view_count'] == null ? 0 : intFromJson(json['view_count']),
  commentCount: json['comment_count'] == null
      ? 0
      : intFromJson(json['comment_count']),
  historyCount: json['history_count'] == null
      ? 0
      : intFromJson(json['history_count']),
);

Map<String, dynamic> _$AuthorStatsToJson(_AuthorStats instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'video_count': instance.videoCount,
      'post_count': instance.postCount,
      'followers': instance.followers,
      'following': instance.following,
      'like_count': instance.likeCount,
      'collect_count': instance.collectCount,
      'view_count': instance.viewCount,
      'comment_count': instance.commentCount,
      'history_count': instance.historyCount,
    };

_HistoryItem _$HistoryItemFromJson(Map<String, dynamic> json) => _HistoryItem(
  id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
  videoId: stringFromJson(json['video_id']),
  title: stringFromJson(json['title']),
  cover: stringFromJson(json['cover']),
  lastEp: (json['last_ep'] as num?)?.toInt(),
  categoryName: stringFromJson(json['category_name']),
  updatedAt: stringFromJson(json['updated_at']),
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
  id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
  content: stringFromJson(json['content']),
  text: stringFromJson(json['text']),
  user: stringFromJson(json['user']),
  userName: stringFromJson(json['user_name']),
  userId: intFromJson(json['user_id']),
  avatar: stringFromJson(json['avatar']),
  avatarColor: stringFromJson(json['avatar_color']),
  createdAt: stringFromJson(json['created_at']),
  likes: intFromJson(json['likes']),
  liked: boolFromJson(json['is_liked']),
  replyTo: stringFromJson(json['reply_to']),
  replyToId: intFromJson(json['reply_to_id']),
  ep: intFromJson(json['ep']),
  replies:
      (json['replies'] as List<dynamic>?)
          ?.map((e) => CommentItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$CommentItemToJson(_CommentItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'content': instance.content,
      'text': instance.text,
      'user': instance.user,
      'user_name': instance.userName,
      'user_id': instance.userId,
      'avatar': instance.avatar,
      'avatar_color': instance.avatarColor,
      'created_at': instance.createdAt,
      'likes': instance.likes,
      'is_liked': instance.liked,
      'reply_to': instance.replyTo,
      'reply_to_id': instance.replyToId,
      'ep': instance.ep,
      'replies': instance.replies,
    };

_FollowUser _$FollowUserFromJson(Map<String, dynamic> json) => _FollowUser(
  id: (json['id'] as num).toInt(),
  nickname: stringFromJson(json['nickname']),
  avatar: stringFromJson(json['avatar']),
  avatarColor: stringFromJson(json['avatar_color']),
  sign: stringFromJson(json['sign']),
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
  title: stringFromJson(json['title']),
  content: stringFromJson(json['content']),
  createdAt: stringFromJson(json['created_at']),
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
  siteName: stringFromJson(json['site_name']),
  logo: stringFromJson(json['logo']),
  cdnHost: stringFromJson(json['cdn_host']),
  apiBase: stringFromJson(json['api_base']),
  coverKey: stringFromJson(json['cover_key']),
  coverIv: stringFromJson(json['cover_iv']),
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

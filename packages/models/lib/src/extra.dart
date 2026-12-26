import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';
import 'video.dart';

part 'extra.freezed.dart';
part 'extra.g.dart';

/// 专题详情
@freezed
abstract class TopicDetail with _$TopicDetail {
  const factory TopicDetail({
    required TopicItem topic,
    @JsonKey(name: 'videos', defaultValue: <VideoCard>[])
    List<VideoCard>? videos,
    @JsonKey(name: 'page', defaultValue: 1) int? page,
    @JsonKey(name: 'pages', defaultValue: 1) int? pages,
    @JsonKey(name: 'total', defaultValue: 0) int? total,
    @JsonKey(name: 'related', defaultValue: <TopicItem>[])
    List<TopicItem>? related,
  }) = _TopicDetail;

  factory TopicDetail.fromJson(Map<String, dynamic> json) =>
      _$TopicDetailFromJson(json);
}

@freezed
abstract class TopicItem with _$TopicItem {
  const factory TopicItem({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    required String title,
    @JsonKey(fromJson: stringFromJson) String? slug,
    @JsonKey(fromJson: stringFromJson) String? cover,
    @JsonKey(fromJson: stringFromJson) String? intro,
    @JsonKey(name: 'video_count') int? videoCount,
  }) = _TopicItem;

  factory TopicItem.fromJson(Map<String, dynamic> json) =>
      _$TopicItemFromJson(json);
}

/// 图文卡片
@freezed
abstract class PostCard with _$PostCard {
  const factory PostCard({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    @JsonKey(fromJson: requiredStringFromJson) required String title,
    @JsonKey(fromJson: stringFromJson) String? cover,
    @JsonKey(fromJson: intFromJson) int? hot,
    @JsonKey(fromJson: stringListFromJson) List<String>? tags,
    @JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,
  }) = _PostCard;

  factory PostCard.fromJson(Map<String, dynamic> json) =>
      _$PostCardFromJson(json);
}

/// 图文正文
@freezed
abstract class PostDetail with _$PostDetail {
  const factory PostDetail({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    @JsonKey(fromJson: requiredStringFromJson) required String title,
    @JsonKey(fromJson: stringFromJson) String? cover,
    @JsonKey(fromJson: stringFromJson) String? content,
    @JsonKey(fromJson: intFromJson) int? hot,
    @JsonKey(fromJson: intFromJson) int? like,
    @JsonKey(fromJson: intFromJson) int? collect,
    @JsonKey(fromJson: stringListFromJson) List<String>? tags,
    @JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,
    @JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,
    @JsonKey(name: 'author_avatar', fromJson: stringFromJson)
    String? authorAvatar,
    @JsonKey(fromJson: boolFromJson) bool? liked,
    @JsonKey(fromJson: boolFromJson) bool? collected,
    @JsonKey(name: 'author_following', fromJson: boolFromJson)
    bool? authorFollowing,
  }) = _PostDetail;

  factory PostDetail.fromJson(Map<String, dynamic> json) =>
      _$PostDetailFromJson(json);
}

/// 作者资料（`/api/users/{uid}`）
///
/// 站点不同版本可能把资料平铺、嵌在 `user` 下，或把统计嵌在 `stats`/`counts` 下；
/// 同时兼容 camelCase 与 `fans`/`followers_count` 等常见别名。
@freezed
abstract class AuthorProfile with _$AuthorProfile {
  const AuthorProfile._();

  const factory AuthorProfile({
    @JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)
    required int id,
    @JsonKey(fromJson: stringFromJson) String? username,
    @JsonKey(fromJson: stringFromJson) String? nickname,
    @JsonKey(fromJson: stringFromJson) String? avatar,
    @JsonKey(name: 'avatar_color', fromJson: stringFromJson)
    String? avatarColor,
    @JsonKey(fromJson: stringFromJson) String? sign,
    @JsonKey(fromJson: stringFromJson) String? desc,
    int? followers,
    @JsonKey(name: 'followers_count') int? followersCount,
    @JsonKey(name: 'fans') int? fans,
    int? following,
    @JsonKey(name: 'following_count') int? followingCount,
    @JsonKey(name: 'like_count') int? likeCount,
    @JsonKey(name: 'collect_count') int? collectCount,
    @JsonKey(name: 'view_count') int? viewCount,
    @JsonKey(name: 'video_count') int? videoCount,
    @JsonKey(name: 'post_count') int? postCount,
    @JsonKey(name: 'is_following', fromJson: boolFromJson) bool? isFollowing,
    @JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,
  }) = _AuthorProfile;

  factory AuthorProfile.fromJson(Map<String, dynamic> json) =>
      _$AuthorProfileFromJson(_normalize(json));

  String get displayName => nickname ?? username ?? (id > 0 ? '用户$id' : '未知作者');

  int get followerTotal => followers ?? followersCount ?? fans ?? 0;

  static Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);

    // 资料可能嵌在 user 节点下
    final rawUser = json['user'];
    if (rawUser is Map) {
      for (final entry in Map<String, dynamic>.from(rawUser).entries) {
        out.putIfAbsent(entry.key, () => entry.value);
      }
    }

    // 统计可能嵌在 stats / counts 节点下
    for (final key in const ['stats', 'counts']) {
      final raw = json[key];
      if (raw is Map) {
        for (final entry in Map<String, dynamic>.from(raw).entries) {
          out.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }

    out['id'] ??= json['uid'] ?? json['user_id'];
    out['nickname'] ??= json['name'] ?? json['user_name'] ?? json['username'];
    out['avatar'] ??= json['avatar_url'];
    out['avatar_color'] ??= json['avatarColor'];
    out['desc'] ??= json['description'] ?? json['intro'] ?? json['bio'];
    out['sign'] ??= json['signature'];
    out['followers'] ??=
        json['fans'] ??
        json['followers_count'] ??
        json['follower_count'] ??
        json['fans_count'];
    out['following'] ??= json['following_count'] ?? json['follow_count'];
    out['like_count'] ??=
        json['likes'] ??
        json['total_likes'] ??
        json['liked_count'] ??
        json['likeCount'];
    out['collect_count'] ??=
        json['collects'] ?? json['favorites'] ?? json['favorite_count'];
    out['view_count'] ??= json['views'] ?? json['view_count'];
    out['video_count'] ??=
        json['videos'] ??
        json['works'] ??
        json['videoCount'] ??
        json['work_count'];
    out['post_count'] ??= json['posts'] ?? json['postCount'];
    out['is_following'] ??=
        json['isFollowing'] ?? json['followed'] ?? json['following_me'];
    out['created_at'] ??= json['createdAt'] ?? json['register_time'];
    return out;
  }
}

/// 作者统计（`/api/users/{uid}/stats`）
@freezed
abstract class AuthorStats with _$AuthorStats {
  const factory AuthorStats({
    @JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0)
    required int userId,
    @JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0)
    int? videoCount,
    @JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0)
    int? postCount,
    @JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0)
    int? followers,
    @JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0)
    int? following,
    @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)
    int? likeCount,
    @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)
    int? collectCount,
    @JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0)
    int? viewCount,
    @JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0)
    int? commentCount,
    @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)
    int? historyCount,
  }) = _AuthorStats;

  factory AuthorStats.fromJson(Map<String, dynamic> json) =>
      _$AuthorStatsFromJson(_normalize(json));

  static Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);
    for (final key in const ['stats', 'counts', 'data']) {
      final raw = json[key];
      if (raw is Map) {
        for (final entry in Map<String, dynamic>.from(raw).entries) {
          out.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }
    out['user_id'] ??= json['uid'] ?? json['id'];
    out['video_count'] ??=
        json['videos'] ??
        json['works'] ??
        json['video_total'] ??
        json['videoCount'];
    out['post_count'] ??= json['posts'] ?? json['post_total'];
    out['followers'] ??=
        json['fans'] ??
        json['followers_count'] ??
        json['follower_count'] ??
        json['fans_count'];
    out['following'] ??= json['following_count'] ?? json['follow_count'];
    out['like_count'] ??=
        json['likes'] ?? json['total_likes'] ?? json['liked_count'];
    out['collect_count'] ??=
        json['collects'] ?? json['favorites'] ?? json['favorite_count'];
    out['view_count'] ??= json['views'] ?? json['play_count'];
    out['comment_count'] ??= json['comments'];
    out['history_count'] ??= json['histories'];
    return out;
  }
}

/// 观看历史 / 收藏
@freezed
abstract class HistoryItem with _$HistoryItem {
  const factory HistoryItem({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) required int id,
    @JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,
    @JsonKey(fromJson: stringFromJson) String? title,
    @JsonKey(fromJson: stringFromJson) String? cover,
    @JsonKey(name: 'last_ep') int? lastEp,
    @JsonKey(name: 'category_name', fromJson: stringFromJson)
    String? categoryName,
    @JsonKey(name: 'updated_at', fromJson: stringFromJson) String? updatedAt,
  }) = _HistoryItem;

  factory HistoryItem.fromJson(Map<String, dynamic> json) =>
      _$HistoryItemFromJson(json);
}

/// 评论（`/api/videos/{id}/comments`）
///
/// 兼容 content/text/body、user 嵌套对象或标量、like_count/likes、
/// reply_to/reply_to_id/pid 等站点常见别名。
@freezed
abstract class CommentItem with _$CommentItem {
  const CommentItem._();

  const factory CommentItem({
    @JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)
    required int id,
    @JsonKey(fromJson: stringFromJson) String? content,

    /// 兼容旧字段：与 content 同步填充
    @JsonKey(fromJson: stringFromJson) String? text,

    /// 用户展示名（user / user_name / nickname / username）
    @JsonKey(fromJson: stringFromJson) String? user,
    @JsonKey(name: 'user_name', fromJson: stringFromJson) String? userName,
    @JsonKey(name: 'user_id', fromJson: intFromJson) int? userId,
    @JsonKey(fromJson: stringFromJson) String? avatar,
    @JsonKey(name: 'avatar_color', fromJson: stringFromJson)
    String? avatarColor,
    @JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,
    @JsonKey(fromJson: intFromJson) int? likes,
    @JsonKey(name: 'is_liked', fromJson: boolFromJson) bool? liked,
    @JsonKey(name: 'reply_to', fromJson: stringFromJson) String? replyTo,
    @JsonKey(name: 'reply_to_id', fromJson: intFromJson) int? replyToId,
    @JsonKey(fromJson: intFromJson) int? ep,
    @JsonKey(defaultValue: <CommentItem>[]) List<CommentItem>? replies,
  }) = _CommentItem;

  factory CommentItem.fromJson(Map<String, dynamic> json) =>
      _$CommentItemFromJson(_normalize(json));

  String get body => content ?? text ?? '';
  String get displayUser => userName ?? user ?? '';
  String get displayAvatar => avatar ?? '';

  static Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);

    final rawUser = json['user'];
    if (rawUser is Map) {
      final u = Map<String, dynamic>.from(rawUser);
      out['user'] ??=
          u['nickname'] ?? u['user_name'] ?? u['username'] ?? u['name'];
      out['user_id'] ??= u['id'] ?? u['user_id'] ?? u['uid'];
      out['avatar'] ??= u['avatar'] ?? u['avatar_url'];
      out['avatar_color'] ??= u['avatar_color'];
    } else if (rawUser != null) {
      out['user'] ??= rawUser.toString();
      final parsedId = intFromJson(rawUser);
      if (parsedId != null) out['user_id'] ??= parsedId;
    }
    out['user_name'] ??=
        json['nickname'] ?? json['username'] ?? json['name'] ?? out['user'];
    out['user'] ??= out['user_name'];
    out['user_id'] ??= json['uid'] ?? json['author_id'];

    final rawContent =
        json['content'] ??
        json['text'] ??
        json['body'] ??
        json['comment'] ??
        json['message'];
    out['content'] = rawContent == null ? null : rawContent.toString();
    out['text'] ??= out['content'];
    out['content'] ??= out['text'];

    out['likes'] ??=
        json['like_count'] ??
        json['likeCount'] ??
        json['liked_count'] ??
        json['like'];
    out['created_at'] ??=
        json['createdAt'] ??
        json['create_time'] ??
        json['add_time'] ??
        json['time'];
    out['reply_to'] ??=
        json['replyTo'] ?? json['reply_to_name'] ?? json['parent_content'];
    out['reply_to_id'] ??=
        json['replyToId'] ??
        json['parent_id'] ??
        json['pid'] ??
        json['to_comment_id'];
    out['is_liked'] ??= json['liked'] ?? json['isLiked'];
    out['ep'] ??= json['episode'] ?? json['ep_num'];
    out['avatar'] ??= json['avatar_url'];
    return out;
  }
}

/// 关注用户
@freezed
abstract class FollowUser with _$FollowUser {
  const factory FollowUser({
    required int id,
    @JsonKey(fromJson: stringFromJson) String? nickname,
    @JsonKey(fromJson: stringFromJson) String? avatar,
    @JsonKey(name: 'avatar_color', fromJson: stringFromJson)
    String? avatarColor,
    @JsonKey(fromJson: stringFromJson) String? sign,
  }) = _FollowUser;

  factory FollowUser.fromJson(Map<String, dynamic> json) =>
      _$FollowUserFromJson(json);
}

/// 消息
@freezed
abstract class MessageItem with _$MessageItem {
  const factory MessageItem({
    required int id,
    @JsonKey(fromJson: stringFromJson) String? title,
    @JsonKey(fromJson: stringFromJson) String? content,
    @JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,
    bool? read,
  }) = _MessageItem;

  factory MessageItem.fromJson(Map<String, dynamic> json) =>
      _$MessageItemFromJson(json);
}

/// 搜索联想
@freezed
abstract class SuggestResult with _$SuggestResult {
  const factory SuggestResult({
    @JsonKey(defaultValue: <String>[]) List<String>? words,
    @JsonKey(defaultValue: <String>[]) List<String>? tags,
    @JsonKey(defaultValue: <VideoCard>[]) List<VideoCard>? content,
  }) = _SuggestResult;

  factory SuggestResult.fromJson(Map<String, dynamic> json) =>
      _$SuggestResultFromJson(json);
}

/// 站点配置（动态覆盖域名 / 封面加密参数）
@freezed
abstract class SiteConfig with _$SiteConfig {
  const factory SiteConfig({
    @JsonKey(name: 'site_name', fromJson: stringFromJson) String? siteName,
    @JsonKey(fromJson: stringFromJson) String? logo,
    @JsonKey(name: 'cdn_host', fromJson: stringFromJson) String? cdnHost,
    @JsonKey(name: 'api_base', fromJson: stringFromJson) String? apiBase,
    @JsonKey(name: 'cover_key', fromJson: stringFromJson) String? coverKey,
    @JsonKey(name: 'cover_iv', fromJson: stringFromJson) String? coverIv,
  }) = _SiteConfig;

  factory SiteConfig.fromJson(Map<String, dynamic> json) =>
      _$SiteConfigFromJson(json);
}

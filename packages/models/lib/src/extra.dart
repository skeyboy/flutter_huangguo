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
    String? slug,
    String? cover,
    String? intro,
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
    required String title,
    String? cover,
    int? hot,
    List<String>? tags,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _PostCard;

  factory PostCard.fromJson(Map<String, dynamic> json) =>
      _$PostCardFromJson(json);
}

/// 图文正文
@freezed
abstract class PostDetail with _$PostDetail {
  const factory PostDetail({
    @JsonKey(name: 'id', fromJson: requiredStringFromJson) required String id,
    required String title,
    String? cover,
    String? content,
    int? hot,
    int? like,
    int? collect,
    List<String>? tags,
    @JsonKey(name: 'author_id') int? authorId,
    @JsonKey(name: 'author_name') String? authorName,
    @JsonKey(name: 'author_avatar') String? authorAvatar,
    bool? liked,
    bool? collected,
    @JsonKey(name: 'author_following') bool? authorFollowing,
  }) = _PostDetail;

  factory PostDetail.fromJson(Map<String, dynamic> json) =>
      _$PostDetailFromJson(json);
}

/// 作者资料
@freezed
abstract class AuthorProfile with _$AuthorProfile {
  const factory AuthorProfile({
    required int id,
    String? nickname,
    String? avatar,
    @JsonKey(name: 'avatar_color') String? avatarColor,
    String? sign,
    String? desc,
    int? followers,
    int? following,
    @JsonKey(name: 'like_count') int? likeCount,
    @JsonKey(name: 'video_count') int? videoCount,
    @JsonKey(name: 'post_count') int? postCount,
    @JsonKey(name: 'is_following') bool? isFollowing,
  }) = _AuthorProfile;

  factory AuthorProfile.fromJson(Map<String, dynamic> json) =>
      _$AuthorProfileFromJson(json);
}

/// 观看历史 / 收藏
@freezed
abstract class HistoryItem with _$HistoryItem {
  const factory HistoryItem({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) required int id,
    @JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,
    String? title,
    String? cover,
    @JsonKey(name: 'last_ep') int? lastEp,
    @JsonKey(name: 'category_name') String? categoryName,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _HistoryItem;

  factory HistoryItem.fromJson(Map<String, dynamic> json) =>
      _$HistoryItemFromJson(json);
}

/// 评论
@freezed
abstract class CommentItem with _$CommentItem {
  const factory CommentItem({
    required int id,
    String? text,
    @JsonKey(name: 'user_name') String? userName,
    String? avatar,
    @JsonKey(name: 'created_at') String? createdAt,
    int? likes,
  }) = _CommentItem;

  factory CommentItem.fromJson(Map<String, dynamic> json) =>
      _$CommentItemFromJson(json);
}

/// 关注用户
@freezed
abstract class FollowUser with _$FollowUser {
  const factory FollowUser({
    required int id,
    String? nickname,
    String? avatar,
    @JsonKey(name: 'avatar_color') String? avatarColor,
    String? sign,
  }) = _FollowUser;

  factory FollowUser.fromJson(Map<String, dynamic> json) =>
      _$FollowUserFromJson(json);
}

/// 消息
@freezed
abstract class MessageItem with _$MessageItem {
  const factory MessageItem({
    required int id,
    String? title,
    String? content,
    @JsonKey(name: 'created_at') String? createdAt,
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
    @JsonKey(name: 'site_name') String? siteName,
    String? logo,
    @JsonKey(name: 'cdn_host') String? cdnHost,
    @JsonKey(name: 'api_base') String? apiBase,
    @JsonKey(name: 'cover_key') String? coverKey,
    @JsonKey(name: 'cover_iv') String? coverIv,
  }) = _SiteConfig;

  factory SiteConfig.fromJson(Map<String, dynamic> json) =>
      _$SiteConfigFromJson(json);
}

/// 用户互动计数（`/api/account/me` 的 counts 节点）
@freezed
abstract class UserCounts with _$UserCounts {
  const factory UserCounts({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) int? like,
    @JsonKey(fromJson: intFromJson, defaultValue: 0) int? collect,
    @JsonKey(fromJson: intFromJson, defaultValue: 0) int? following,
    @JsonKey(fromJson: intFromJson, defaultValue: 0) int? history,
  }) = _UserCounts;

  factory UserCounts.fromJson(Map<String, dynamic> json) =>
      _$UserCountsFromJson(json);
}

/// 用户已互动的作品 / 作者 id（`/api/account/me` 的 interactions 节点）
@freezed
abstract class UserInteractions with _$UserInteractions {
  const factory UserInteractions({
    @JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson)
    List<int>? favoriteVideoIds,
    @JsonKey(name: 'like_video_ids', fromJson: intListFromJson)
    List<int>? likeVideoIds,
    @JsonKey(name: 'follow_user_ids', fromJson: intListFromJson)
    List<int>? followUserIds,
  }) = _UserInteractions;

  factory UserInteractions.fromJson(Map<String, dynamic> json) =>
      _$UserInteractionsFromJson(json);
}

/// 当前登录用户（个人中心资料卡 / 统计 / 互动状态）
@freezed
abstract class UserProfile with _$UserProfile {
  const UserProfile._();

  const factory UserProfile({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) required int id,
    String? username,
    String? nickname,
    String? avatar,
    @JsonKey(name: 'avatar_color') String? avatarColor,
    String? sign,
    String? desc,
    String? phone,
    UserCounts? counts,
    UserInteractions? interactions,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  /// 昵称优先，回落账号名
  String get displayName {
    final nick = nickname?.trim() ?? '';
    if (nick.isNotEmpty) return nick;
    return username?.trim() ?? '';
  }

  int get likeCount => counts?.like ?? 0;
  int get collectCount => counts?.collect ?? 0;
  int get followingCount => counts?.following ?? 0;
  int get historyCount => counts?.history ?? 0;
}

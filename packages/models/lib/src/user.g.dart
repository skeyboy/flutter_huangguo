// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  id: json['id'] == null ? 0 : intFromJson(json['id']) ?? 0,
  username: json['username'] as String? ?? '',
  nickname: json['nickname'] as String? ?? '',
  avatar: json['avatar'] as String? ?? '',
  avatarColor: json['avatar_color'] as String? ?? '#8C8C8C',
  sign: json['sign'] as String? ?? '',
  desc: json['desc'] as String? ?? '',
  likeCount: json['like_count'] == null
      ? 0
      : intFromJson(json['like_count']) ?? 0,
  collectCount: json['collect_count'] == null
      ? 0
      : intFromJson(json['collect_count']) ?? 0,
  followingCount: json['following_count'] == null
      ? 0
      : intFromJson(json['following_count']) ?? 0,
  historyCount: json['history_count'] == null
      ? 0
      : intFromJson(json['history_count']) ?? 0,
  favoriteVideoIds: json['favorite_video_ids'] == null
      ? []
      : intListFromJson(json['favorite_video_ids']) ?? [],
  likeVideoIds: json['like_video_ids'] == null
      ? []
      : intListFromJson(json['like_video_ids']) ?? [],
  followUserIds: json['follow_user_ids'] == null
      ? []
      : intListFromJson(json['follow_user_ids']) ?? [],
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
      'like_count': instance.likeCount,
      'collect_count': instance.collectCount,
      'following_count': instance.followingCount,
      'history_count': instance.historyCount,
      'favorite_video_ids': instance.favoriteVideoIds,
      'like_video_ids': instance.likeVideoIds,
      'follow_user_ids': instance.followUserIds,
    };

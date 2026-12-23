import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';

part 'user.freezed.dart';
part 'user.g.dart';

/// 当前登录用户（对齐参考项目 HgUser）。
///
/// 服务端同时存在两种结构：
/// - `{counts:{like,collect,following,history}, interactions:{...}}`
/// - 顶层同名字段（含 camelCase）
/// 这里在 fromJson 前统一归一化，业务层无需关心差异。
@freezed
abstract class UserProfile with _$UserProfile {
  const factory UserProfile({
    @JsonKey(fromJson: intFromJson, defaultValue: 0) required int id,
    @JsonKey(defaultValue: '') required String username,
    @JsonKey(defaultValue: '') required String nickname,
    @JsonKey(defaultValue: '') required String avatar,
    @JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C')
    required String avatarColor,
    @JsonKey(defaultValue: '') required String sign,
    @JsonKey(defaultValue: '') required String desc,
    @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)
    required int likeCount,
    @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)
    required int collectCount,
    @JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0)
    required int followingCount,
    @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)
    required int historyCount,
    @JsonKey(
      name: 'favorite_video_ids',
      fromJson: intListFromJson,
      defaultValue: <int>[],
    )
    required List<int> favoriteVideoIds,
    @JsonKey(
      name: 'like_video_ids',
      fromJson: intListFromJson,
      defaultValue: <int>[],
    )
    required List<int> likeVideoIds,
    @JsonKey(
      name: 'follow_user_ids',
      fromJson: intListFromJson,
      defaultValue: <int>[],
    )
    required List<int> followUserIds,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(_normalize(json));

  /// 未登录时的空用户（头像色与参考项目一致）
  static UserProfile empty() => const UserProfile(
        id: 0,
        username: '',
        nickname: '',
        avatar: '',
        avatarColor: '#8C8C8C',
        sign: '',
        desc: '',
        likeCount: 0,
        collectCount: 0,
        followingCount: 0,
        historyCount: 0,
        favoriteVideoIds: <int>[],
        likeVideoIds: <int>[],
        followUserIds: <int>[],
      );

  static Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final out = Map<String, dynamic>.from(json);

    final counts = json['counts'];
    if (counts is Map) {
      out['like_count'] ??= counts['like'] ?? counts['like_count'];
      out['collect_count'] ??= counts['collect'] ?? counts['collect_count'];
      out['following_count'] ??=
          counts['following'] ?? counts['following_count'];
      out['history_count'] ??= counts['history'] ?? counts['history_count'];
    }
    final interactions = json['interactions'];
    if (interactions is Map) {
      out['favorite_video_ids'] ??= interactions['favorite_video_ids'];
      out['like_video_ids'] ??= interactions['like_video_ids'];
      out['follow_user_ids'] ??= interactions['follow_user_ids'];
    }

    // 顶层 camelCase 兜底（安全存储中的历史 JSON 可能来自旧版本）
    out['avatar_color'] ??= json['avatarColor'];
    out['like_count'] ??= json['likeCount'];
    out['collect_count'] ??= json['collectCount'];
    out['following_count'] ??= json['followingCount'];
    out['history_count'] ??= json['historyCount'];
    out['favorite_video_ids'] ??= json['favoriteVideoIds'];
    out['like_video_ids'] ??= json['likeVideoIds'];
    out['follow_user_ids'] ??= json['followUserIds'];
    return out;
  }
}

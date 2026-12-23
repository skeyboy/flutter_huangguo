// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserProfile {

@JsonKey(fromJson: intFromJson, defaultValue: 0) int get id;@JsonKey(defaultValue: '') String get username;@JsonKey(defaultValue: '') String get nickname;@JsonKey(defaultValue: '') String get avatar;@JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C') String get avatarColor;@JsonKey(defaultValue: '') String get sign;@JsonKey(defaultValue: '') String get desc;@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int get likeCount;@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int get collectCount;@JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0) int get followingCount;@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int get historyCount;@JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get favoriteVideoIds;@JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get likeVideoIds;@JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get followUserIds;
/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserProfileCopyWith<UserProfile> get copyWith => _$UserProfileCopyWithImpl<UserProfile>(this as UserProfile, _$identity);

  /// Serializes this UserProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.nickname, _this.nickname) || other.nickname == _this.nickname)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.avatarColor, _this.avatarColor) || other.avatarColor == _this.avatarColor)&&(identical(other.sign, _this.sign) || other.sign == _this.sign)&&(identical(other.desc, _this.desc) || other.desc == _this.desc)&&(identical(other.likeCount, _this.likeCount) || other.likeCount == _this.likeCount)&&(identical(other.collectCount, _this.collectCount) || other.collectCount == _this.collectCount)&&(identical(other.followingCount, _this.followingCount) || other.followingCount == _this.followingCount)&&(identical(other.historyCount, _this.historyCount) || other.historyCount == _this.historyCount)&&const DeepCollectionEquality().equals(other.favoriteVideoIds, _this.favoriteVideoIds)&&const DeepCollectionEquality().equals(other.likeVideoIds, _this.likeVideoIds)&&const DeepCollectionEquality().equals(other.followUserIds, _this.followUserIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserProfile;
  return Object.hash(runtimeType,_this.id,_this.username,_this.nickname,_this.avatar,_this.avatarColor,_this.sign,_this.desc,_this.likeCount,_this.collectCount,_this.followingCount,_this.historyCount,const DeepCollectionEquality().hash(_this.favoriteVideoIds),const DeepCollectionEquality().hash(_this.likeVideoIds),const DeepCollectionEquality().hash(_this.followUserIds));
}

@override
String toString() {
  final _this = this as UserProfile;
  return 'UserProfile(id: ${_this.id}, username: ${_this.username}, nickname: ${_this.nickname}, avatar: ${_this.avatar}, avatarColor: ${_this.avatarColor}, sign: ${_this.sign}, desc: ${_this.desc}, likeCount: ${_this.likeCount}, collectCount: ${_this.collectCount}, followingCount: ${_this.followingCount}, historyCount: ${_this.historyCount}, favoriteVideoIds: ${_this.favoriteVideoIds}, likeVideoIds: ${_this.likeVideoIds}, followUserIds: ${_this.followUserIds})';
}


}

/// @nodoc
abstract mixin class $UserProfileCopyWith<$Res>  {
  factory $UserProfileCopyWith(UserProfile value, $Res Function(UserProfile) _then) = _$UserProfileCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(defaultValue: '') String username,@JsonKey(defaultValue: '') String nickname,@JsonKey(defaultValue: '') String avatar,@JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C') String avatarColor,@JsonKey(defaultValue: '') String sign,@JsonKey(defaultValue: '') String desc,@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int likeCount,@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int collectCount,@JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0) int followingCount,@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int historyCount,@JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> favoriteVideoIds,@JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> likeVideoIds,@JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> followUserIds
});




}
/// @nodoc
class _$UserProfileCopyWithImpl<$Res>
    implements $UserProfileCopyWith<$Res> {
  _$UserProfileCopyWithImpl(this._self, this._then);

  final UserProfile _self;
  final $Res Function(UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? username = null,Object? nickname = null,Object? avatar = null,Object? avatarColor = null,Object? sign = null,Object? desc = null,Object? likeCount = null,Object? collectCount = null,Object? followingCount = null,Object? historyCount = null,Object? favoriteVideoIds = null,Object? likeVideoIds = null,Object? followUserIds = null,}) {
  return _then(UserProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nickname: null == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String,avatar: null == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String,avatarColor: null == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String,sign: null == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String,desc: null == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,collectCount: null == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int,followingCount: null == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int,historyCount: null == historyCount ? _self.historyCount : historyCount // ignore: cast_nullable_to_non_nullable
as int,favoriteVideoIds: null == favoriteVideoIds ? _self.favoriteVideoIds : favoriteVideoIds // ignore: cast_nullable_to_non_nullable
as List<int>,likeVideoIds: null == likeVideoIds ? _self.likeVideoIds : likeVideoIds // ignore: cast_nullable_to_non_nullable
as List<int>,followUserIds: null == followUserIds ? _self.followUserIds : followUserIds // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [UserProfile].
extension UserProfilePatterns on UserProfile {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserProfile value)  $default,){
final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserProfile value)?  $default,){
final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(defaultValue: '')  String username, @JsonKey(defaultValue: '')  String nickname, @JsonKey(defaultValue: '')  String avatar, @JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C')  String avatarColor, @JsonKey(defaultValue: '')  String sign, @JsonKey(defaultValue: '')  String desc, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int collectCount, @JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0)  int followingCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int historyCount, @JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> favoriteVideoIds, @JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> likeVideoIds, @JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> followUserIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.likeCount,_that.collectCount,_that.followingCount,_that.historyCount,_that.favoriteVideoIds,_that.likeVideoIds,_that.followUserIds);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(defaultValue: '')  String username, @JsonKey(defaultValue: '')  String nickname, @JsonKey(defaultValue: '')  String avatar, @JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C')  String avatarColor, @JsonKey(defaultValue: '')  String sign, @JsonKey(defaultValue: '')  String desc, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int collectCount, @JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0)  int followingCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int historyCount, @JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> favoriteVideoIds, @JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> likeVideoIds, @JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> followUserIds)  $default,) {final _that = this;
switch (_that) {
case _UserProfile():
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.likeCount,_that.collectCount,_that.followingCount,_that.historyCount,_that.favoriteVideoIds,_that.likeVideoIds,_that.followUserIds);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(defaultValue: '')  String username, @JsonKey(defaultValue: '')  String nickname, @JsonKey(defaultValue: '')  String avatar, @JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C')  String avatarColor, @JsonKey(defaultValue: '')  String sign, @JsonKey(defaultValue: '')  String desc, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int collectCount, @JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0)  int followingCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int historyCount, @JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> favoriteVideoIds, @JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> likeVideoIds, @JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[])  List<int> followUserIds)?  $default,) {final _that = this;
switch (_that) {
case _UserProfile() when $default != null:
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.likeCount,_that.collectCount,_that.followingCount,_that.historyCount,_that.favoriteVideoIds,_that.likeVideoIds,_that.followUserIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserProfile implements UserProfile {
  const _UserProfile({@JsonKey(fromJson: intFromJson, defaultValue: 0) required this.id, @JsonKey(defaultValue: '') required this.username, @JsonKey(defaultValue: '') required this.nickname, @JsonKey(defaultValue: '') required this.avatar, @JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C') required this.avatarColor, @JsonKey(defaultValue: '') required this.sign, @JsonKey(defaultValue: '') required this.desc, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) required this.likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) required this.collectCount, @JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0) required this.followingCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) required this.historyCount, @JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) required  List<int> favoriteVideoIds, @JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) required  List<int> likeVideoIds, @JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[]) required  List<int> followUserIds}): _favoriteVideoIds = favoriteVideoIds,_likeVideoIds = likeVideoIds,_followUserIds = followUserIds;
  factory _UserProfile.fromJson(Map<String, dynamic> json) => _$UserProfileFromJson(json);

@override@JsonKey(fromJson: intFromJson, defaultValue: 0) final  int id;
@override@JsonKey(defaultValue: '') final  String username;
@override@JsonKey(defaultValue: '') final  String nickname;
@override@JsonKey(defaultValue: '') final  String avatar;
@override@JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C') final  String avatarColor;
@override@JsonKey(defaultValue: '') final  String sign;
@override@JsonKey(defaultValue: '') final  String desc;
@override@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) final  int likeCount;
@override@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) final  int collectCount;
@override@JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0) final  int followingCount;
@override@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) final  int historyCount;
 final  List<int> _favoriteVideoIds;
@override@JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get favoriteVideoIds {
  if (_favoriteVideoIds is EqualUnmodifiableListView) return _favoriteVideoIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_favoriteVideoIds);
}

 final  List<int> _likeVideoIds;
@override@JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get likeVideoIds {
  if (_likeVideoIds is EqualUnmodifiableListView) return _likeVideoIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_likeVideoIds);
}

 final  List<int> _followUserIds;
@override@JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> get followUserIds {
  if (_followUserIds is EqualUnmodifiableListView) return _followUserIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_followUserIds);
}


/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserProfileCopyWith<_UserProfile> get copyWith => __$UserProfileCopyWithImpl<_UserProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserProfileToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.username, username) || other.username == username)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.avatarColor, avatarColor) || other.avatarColor == avatarColor)&&(identical(other.sign, sign) || other.sign == sign)&&(identical(other.desc, desc) || other.desc == desc)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&(identical(other.collectCount, collectCount) || other.collectCount == collectCount)&&(identical(other.followingCount, followingCount) || other.followingCount == followingCount)&&(identical(other.historyCount, historyCount) || other.historyCount == historyCount)&&const DeepCollectionEquality().equals(other.favoriteVideoIds, _favoriteVideoIds)&&const DeepCollectionEquality().equals(other.likeVideoIds, _likeVideoIds)&&const DeepCollectionEquality().equals(other.followUserIds, _followUserIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,username,nickname,avatar,avatarColor,sign,desc,likeCount,collectCount,followingCount,historyCount,const DeepCollectionEquality().hash(_favoriteVideoIds),const DeepCollectionEquality().hash(_likeVideoIds),const DeepCollectionEquality().hash(_followUserIds));
}

@override
String toString() {
    return 'UserProfile(id: $id, username: $username, nickname: $nickname, avatar: $avatar, avatarColor: $avatarColor, sign: $sign, desc: $desc, likeCount: $likeCount, collectCount: $collectCount, followingCount: $followingCount, historyCount: $historyCount, favoriteVideoIds: $favoriteVideoIds, likeVideoIds: $likeVideoIds, followUserIds: $followUserIds)';
}


}

/// @nodoc
abstract mixin class _$UserProfileCopyWith<$Res> implements $UserProfileCopyWith<$Res> {
  factory _$UserProfileCopyWith(_UserProfile value, $Res Function(_UserProfile) _then) = __$UserProfileCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(defaultValue: '') String username,@JsonKey(defaultValue: '') String nickname,@JsonKey(defaultValue: '') String avatar,@JsonKey(name: 'avatar_color', defaultValue: '#8C8C8C') String avatarColor,@JsonKey(defaultValue: '') String sign,@JsonKey(defaultValue: '') String desc,@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int likeCount,@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int collectCount,@JsonKey(name: 'following_count', fromJson: intFromJson, defaultValue: 0) int followingCount,@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int historyCount,@JsonKey(name: 'favorite_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> favoriteVideoIds,@JsonKey(name: 'like_video_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> likeVideoIds,@JsonKey(name: 'follow_user_ids', fromJson: intListFromJson, defaultValue: <int>[]) List<int> followUserIds
});




}
/// @nodoc
class __$UserProfileCopyWithImpl<$Res>
    implements _$UserProfileCopyWith<$Res> {
  __$UserProfileCopyWithImpl(this._self, this._then);

  final _UserProfile _self;
  final $Res Function(_UserProfile) _then;

/// Create a copy of UserProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? username = null,Object? nickname = null,Object? avatar = null,Object? avatarColor = null,Object? sign = null,Object? desc = null,Object? likeCount = null,Object? collectCount = null,Object? followingCount = null,Object? historyCount = null,Object? favoriteVideoIds = null,Object? likeVideoIds = null,Object? followUserIds = null,}) {
  return _then(_UserProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,nickname: null == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String,avatar: null == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String,avatarColor: null == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String,sign: null == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String,desc: null == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String,likeCount: null == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int,collectCount: null == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int,followingCount: null == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int,historyCount: null == historyCount ? _self.historyCount : historyCount // ignore: cast_nullable_to_non_nullable
as int,favoriteVideoIds: null == favoriteVideoIds ? _self._favoriteVideoIds : favoriteVideoIds // ignore: cast_nullable_to_non_nullable
as List<int>,likeVideoIds: null == likeVideoIds ? _self._likeVideoIds : likeVideoIds // ignore: cast_nullable_to_non_nullable
as List<int>,followUserIds: null == followUserIds ? _self._followUserIds : followUserIds // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}

// dart format on

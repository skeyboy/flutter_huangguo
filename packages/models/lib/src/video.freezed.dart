// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'video.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VideoCard {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id;@JsonKey(name: 'title') String get title;@JsonKey(name: 'cover', defaultValue: '') String? get cover;@JsonKey(name: 'image') String? get image;@JsonKey(name: 'desc') String? get desc;@JsonKey(name: 'description') String? get description;@JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0) double? get score;@JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) int? get hot;@JsonKey(name: 'like_count') int? get likes;@JsonKey(name: 'collect_count') int? get favorites;@JsonKey(name: 'comment_count') int? get comments;@JsonKey(name: 'episode_count', defaultValue: 0) int? get episodeCount;@JsonKey(name: 'is_finished', defaultValue: false) bool? get isFinished;@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? get durationSec;@JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[]) List<String>? get tags;@JsonKey(name: 'badge') String? get badge;@JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false) bool? get isHot;@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? get cateId;@JsonKey(name: 'created_at') String? get createdAt;@JsonKey(name: 'play_at') String? get updatedAt;@JsonKey(name: 'author_id', fromJson: intFromJson) int? get authorId;@JsonKey(name: 'author_name', fromJson: stringFromJson) String? get authorName;@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? get authorAvatar;
/// Create a copy of VideoCard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VideoCardCopyWith<VideoCard> get copyWith => _$VideoCardCopyWithImpl<VideoCard>(this as VideoCard, _$identity);

  /// Serializes this VideoCard to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VideoCard;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VideoCard&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.image, _this.image) || other.image == _this.image)&&(identical(other.desc, _this.desc) || other.desc == _this.desc)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.score, _this.score) || other.score == _this.score)&&(identical(other.hot, _this.hot) || other.hot == _this.hot)&&(identical(other.likes, _this.likes) || other.likes == _this.likes)&&(identical(other.favorites, _this.favorites) || other.favorites == _this.favorites)&&(identical(other.comments, _this.comments) || other.comments == _this.comments)&&(identical(other.episodeCount, _this.episodeCount) || other.episodeCount == _this.episodeCount)&&(identical(other.isFinished, _this.isFinished) || other.isFinished == _this.isFinished)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.badge, _this.badge) || other.badge == _this.badge)&&(identical(other.isHot, _this.isHot) || other.isHot == _this.isHot)&&(identical(other.cateId, _this.cateId) || other.cateId == _this.cateId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.authorId, _this.authorId) || other.authorId == _this.authorId)&&(identical(other.authorName, _this.authorName) || other.authorName == _this.authorName)&&(identical(other.authorAvatar, _this.authorAvatar) || other.authorAvatar == _this.authorAvatar));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VideoCard;
  return Object.hashAll([runtimeType,_this.id,_this.title,_this.cover,_this.image,_this.desc,_this.description,_this.score,_this.hot,_this.likes,_this.favorites,_this.comments,_this.episodeCount,_this.isFinished,_this.durationSec,const DeepCollectionEquality().hash(_this.tags),_this.badge,_this.isHot,_this.cateId,_this.createdAt,_this.updatedAt,_this.authorId,_this.authorName,_this.authorAvatar]);
}

@override
String toString() {
  final _this = this as VideoCard;
  return 'VideoCard(id: ${_this.id}, title: ${_this.title}, cover: ${_this.cover}, image: ${_this.image}, desc: ${_this.desc}, description: ${_this.description}, score: ${_this.score}, hot: ${_this.hot}, likes: ${_this.likes}, favorites: ${_this.favorites}, comments: ${_this.comments}, episodeCount: ${_this.episodeCount}, isFinished: ${_this.isFinished}, durationSec: ${_this.durationSec}, tags: ${_this.tags}, badge: ${_this.badge}, isHot: ${_this.isHot}, cateId: ${_this.cateId}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, authorId: ${_this.authorId}, authorName: ${_this.authorName}, authorAvatar: ${_this.authorAvatar})';
}


}

/// @nodoc
abstract mixin class $VideoCardCopyWith<$Res>  {
  factory $VideoCardCopyWith(VideoCard value, $Res Function(VideoCard) _then) = _$VideoCardCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id,@JsonKey(name: 'title') String title,@JsonKey(name: 'cover', defaultValue: '') String? cover,@JsonKey(name: 'image') String? image,@JsonKey(name: 'desc') String? desc,@JsonKey(name: 'description') String? description,@JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0) double? score,@JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) int? hot,@JsonKey(name: 'like_count') int? likes,@JsonKey(name: 'collect_count') int? favorites,@JsonKey(name: 'comment_count') int? comments,@JsonKey(name: 'episode_count', defaultValue: 0) int? episodeCount,@JsonKey(name: 'is_finished', defaultValue: false) bool? isFinished,@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? durationSec,@JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[]) List<String>? tags,@JsonKey(name: 'badge') String? badge,@JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false) bool? isHot,@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,@JsonKey(name: 'created_at') String? createdAt,@JsonKey(name: 'play_at') String? updatedAt,@JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,@JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar
});




}
/// @nodoc
class _$VideoCardCopyWithImpl<$Res>
    implements $VideoCardCopyWith<$Res> {
  _$VideoCardCopyWithImpl(this._self, this._then);

  final VideoCard _self;
  final $Res Function(VideoCard) _then;

/// Create a copy of VideoCard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? image = freezed,Object? desc = freezed,Object? description = freezed,Object? score = freezed,Object? hot = freezed,Object? likes = freezed,Object? favorites = freezed,Object? comments = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? durationSec = freezed,Object? tags = freezed,Object? badge = freezed,Object? isHot = freezed,Object? cateId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,}) {
  return _then(VideoCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,likes: freezed == likes ? _self.likes : likes // ignore: cast_nullable_to_non_nullable
as int?,favorites: freezed == favorites ? _self.favorites : favorites // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,badge: freezed == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String?,isHot: freezed == isHot ? _self.isHot : isHot // ignore: cast_nullable_to_non_nullable
as bool?,cateId: freezed == cateId ? _self.cateId : cateId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VideoCard].
extension VideoCardPatterns on VideoCard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VideoCard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VideoCard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VideoCard value)  $default,){
final _that = this;
switch (_that) {
case _VideoCard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VideoCard value)?  $default,){
final _that = this;
switch (_that) {
case _VideoCard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'title')  String title, @JsonKey(name: 'cover', defaultValue: '')  String? cover, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'desc')  String? desc, @JsonKey(name: 'description')  String? description, @JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0)  double? score, @JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0)  int? hot, @JsonKey(name: 'like_count')  int? likes, @JsonKey(name: 'collect_count')  int? favorites, @JsonKey(name: 'comment_count')  int? comments, @JsonKey(name: 'episode_count', defaultValue: 0)  int? episodeCount, @JsonKey(name: 'is_finished', defaultValue: false)  bool? isFinished, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[])  List<String>? tags, @JsonKey(name: 'badge')  String? badge, @JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false)  bool? isHot, @JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'play_at')  String? updatedAt, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VideoCard() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.image,_that.desc,_that.description,_that.score,_that.hot,_that.likes,_that.favorites,_that.comments,_that.episodeCount,_that.isFinished,_that.durationSec,_that.tags,_that.badge,_that.isHot,_that.cateId,_that.createdAt,_that.updatedAt,_that.authorId,_that.authorName,_that.authorAvatar);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'title')  String title, @JsonKey(name: 'cover', defaultValue: '')  String? cover, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'desc')  String? desc, @JsonKey(name: 'description')  String? description, @JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0)  double? score, @JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0)  int? hot, @JsonKey(name: 'like_count')  int? likes, @JsonKey(name: 'collect_count')  int? favorites, @JsonKey(name: 'comment_count')  int? comments, @JsonKey(name: 'episode_count', defaultValue: 0)  int? episodeCount, @JsonKey(name: 'is_finished', defaultValue: false)  bool? isFinished, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[])  List<String>? tags, @JsonKey(name: 'badge')  String? badge, @JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false)  bool? isHot, @JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'play_at')  String? updatedAt, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar)  $default,) {final _that = this;
switch (_that) {
case _VideoCard():
return $default(_that.id,_that.title,_that.cover,_that.image,_that.desc,_that.description,_that.score,_that.hot,_that.likes,_that.favorites,_that.comments,_that.episodeCount,_that.isFinished,_that.durationSec,_that.tags,_that.badge,_that.isHot,_that.cateId,_that.createdAt,_that.updatedAt,_that.authorId,_that.authorName,_that.authorAvatar);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'title')  String title, @JsonKey(name: 'cover', defaultValue: '')  String? cover, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'desc')  String? desc, @JsonKey(name: 'description')  String? description, @JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0)  double? score, @JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0)  int? hot, @JsonKey(name: 'like_count')  int? likes, @JsonKey(name: 'collect_count')  int? favorites, @JsonKey(name: 'comment_count')  int? comments, @JsonKey(name: 'episode_count', defaultValue: 0)  int? episodeCount, @JsonKey(name: 'is_finished', defaultValue: false)  bool? isFinished, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[])  List<String>? tags, @JsonKey(name: 'badge')  String? badge, @JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false)  bool? isHot, @JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'created_at')  String? createdAt, @JsonKey(name: 'play_at')  String? updatedAt, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar)?  $default,) {final _that = this;
switch (_that) {
case _VideoCard() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.image,_that.desc,_that.description,_that.score,_that.hot,_that.likes,_that.favorites,_that.comments,_that.episodeCount,_that.isFinished,_that.durationSec,_that.tags,_that.badge,_that.isHot,_that.cateId,_that.createdAt,_that.updatedAt,_that.authorId,_that.authorName,_that.authorAvatar);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VideoCard implements VideoCard {
  const _VideoCard({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, @JsonKey(name: 'title') required this.title, @JsonKey(name: 'cover', defaultValue: '') this.cover, @JsonKey(name: 'image') this.image, @JsonKey(name: 'desc') this.desc, @JsonKey(name: 'description') this.description, @JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0) this.score, @JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) this.hot, @JsonKey(name: 'like_count') this.likes, @JsonKey(name: 'collect_count') this.favorites, @JsonKey(name: 'comment_count') this.comments, @JsonKey(name: 'episode_count', defaultValue: 0) this.episodeCount, @JsonKey(name: 'is_finished', defaultValue: false) this.isFinished, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) this.durationSec, @JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[])  List<String>? tags, @JsonKey(name: 'badge') this.badge, @JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false) this.isHot, @JsonKey(name: 'cate_id', fromJson: stringFromJson) this.cateId, @JsonKey(name: 'created_at') this.createdAt, @JsonKey(name: 'play_at') this.updatedAt, @JsonKey(name: 'author_id', fromJson: intFromJson) this.authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson) this.authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson) this.authorAvatar}): _tags = tags;
  factory _VideoCard.fromJson(Map<String, dynamic> json) => _$VideoCardFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override@JsonKey(name: 'title') final  String title;
@override@JsonKey(name: 'cover', defaultValue: '') final  String? cover;
@override@JsonKey(name: 'image') final  String? image;
@override@JsonKey(name: 'desc') final  String? desc;
@override@JsonKey(name: 'description') final  String? description;
@override@JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0) final  double? score;
@override@JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) final  int? hot;
@override@JsonKey(name: 'like_count') final  int? likes;
@override@JsonKey(name: 'collect_count') final  int? favorites;
@override@JsonKey(name: 'comment_count') final  int? comments;
@override@JsonKey(name: 'episode_count', defaultValue: 0) final  int? episodeCount;
@override@JsonKey(name: 'is_finished', defaultValue: false) final  bool? isFinished;
@override@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) final  int? durationSec;
 final  List<String>? _tags;
@override@JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[]) List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: 'badge') final  String? badge;
@override@JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false) final  bool? isHot;
@override@JsonKey(name: 'cate_id', fromJson: stringFromJson) final  String? cateId;
@override@JsonKey(name: 'created_at') final  String? createdAt;
@override@JsonKey(name: 'play_at') final  String? updatedAt;
@override@JsonKey(name: 'author_id', fromJson: intFromJson) final  int? authorId;
@override@JsonKey(name: 'author_name', fromJson: stringFromJson) final  String? authorName;
@override@JsonKey(name: 'author_avatar', fromJson: stringFromJson) final  String? authorAvatar;

/// Create a copy of VideoCard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VideoCardCopyWith<_VideoCard> get copyWith => __$VideoCardCopyWithImpl<_VideoCard>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VideoCardToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VideoCard&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.image, image) || other.image == image)&&(identical(other.desc, desc) || other.desc == desc)&&(identical(other.description, description) || other.description == description)&&(identical(other.score, score) || other.score == score)&&(identical(other.hot, hot) || other.hot == hot)&&(identical(other.likes, likes) || other.likes == likes)&&(identical(other.favorites, favorites) || other.favorites == favorites)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.episodeCount, episodeCount) || other.episodeCount == episodeCount)&&(identical(other.isFinished, isFinished) || other.isFinished == isFinished)&&(identical(other.durationSec, durationSec) || other.durationSec == durationSec)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.badge, badge) || other.badge == badge)&&(identical(other.isHot, isHot) || other.isHot == isHot)&&(identical(other.cateId, cateId) || other.cateId == cateId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.authorName, authorName) || other.authorName == authorName)&&(identical(other.authorAvatar, authorAvatar) || other.authorAvatar == authorAvatar));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,title,cover,image,desc,description,score,hot,likes,favorites,comments,episodeCount,isFinished,durationSec,const DeepCollectionEquality().hash(_tags),badge,isHot,cateId,createdAt,updatedAt,authorId,authorName,authorAvatar]);
}

@override
String toString() {
    return 'VideoCard(id: $id, title: $title, cover: $cover, image: $image, desc: $desc, description: $description, score: $score, hot: $hot, likes: $likes, favorites: $favorites, comments: $comments, episodeCount: $episodeCount, isFinished: $isFinished, durationSec: $durationSec, tags: $tags, badge: $badge, isHot: $isHot, cateId: $cateId, createdAt: $createdAt, updatedAt: $updatedAt, authorId: $authorId, authorName: $authorName, authorAvatar: $authorAvatar)';
}


}

/// @nodoc
abstract mixin class _$VideoCardCopyWith<$Res> implements $VideoCardCopyWith<$Res> {
  factory _$VideoCardCopyWith(_VideoCard value, $Res Function(_VideoCard) _then) = __$VideoCardCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id,@JsonKey(name: 'title') String title,@JsonKey(name: 'cover', defaultValue: '') String? cover,@JsonKey(name: 'image') String? image,@JsonKey(name: 'desc') String? desc,@JsonKey(name: 'description') String? description,@JsonKey(name: 'score', fromJson: doubleFromJson, defaultValue: 0.0) double? score,@JsonKey(name: 'hot', fromJson: intFromJson, defaultValue: 0) int? hot,@JsonKey(name: 'like_count') int? likes,@JsonKey(name: 'collect_count') int? favorites,@JsonKey(name: 'comment_count') int? comments,@JsonKey(name: 'episode_count', defaultValue: 0) int? episodeCount,@JsonKey(name: 'is_finished', defaultValue: false) bool? isFinished,@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? durationSec,@JsonKey(name: 'tags', fromJson: stringListFromJson, defaultValue: <String>[]) List<String>? tags,@JsonKey(name: 'badge') String? badge,@JsonKey(name: 'is_hot', fromJson: boolFromJson, defaultValue: false) bool? isHot,@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,@JsonKey(name: 'created_at') String? createdAt,@JsonKey(name: 'play_at') String? updatedAt,@JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,@JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar
});




}
/// @nodoc
class __$VideoCardCopyWithImpl<$Res>
    implements _$VideoCardCopyWith<$Res> {
  __$VideoCardCopyWithImpl(this._self, this._then);

  final _VideoCard _self;
  final $Res Function(_VideoCard) _then;

/// Create a copy of VideoCard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? image = freezed,Object? desc = freezed,Object? description = freezed,Object? score = freezed,Object? hot = freezed,Object? likes = freezed,Object? favorites = freezed,Object? comments = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? durationSec = freezed,Object? tags = freezed,Object? badge = freezed,Object? isHot = freezed,Object? cateId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,}) {
  return _then(_VideoCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,likes: freezed == likes ? _self.likes : likes // ignore: cast_nullable_to_non_nullable
as int?,favorites: freezed == favorites ? _self.favorites : favorites // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,badge: freezed == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String?,isHot: freezed == isHot ? _self.isHot : isHot // ignore: cast_nullable_to_non_nullable
as bool?,cateId: freezed == cateId ? _self.cateId : cateId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$HomeBanner {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id;@JsonKey(name: 'video_id', fromJson: stringFromJson) String? get videoId;@JsonKey(name: 'title') String get title;@JsonKey(name: 'image') String? get image;@JsonKey(name: 'score', fromJson: doubleFromJson) double? get score;@JsonKey(name: 'desc') String? get desc;
/// Create a copy of HomeBanner
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeBannerCopyWith<HomeBanner> get copyWith => _$HomeBannerCopyWithImpl<HomeBanner>(this as HomeBanner, _$identity);

  /// Serializes this HomeBanner to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HomeBanner;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeBanner&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.videoId, _this.videoId) || other.videoId == _this.videoId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.image, _this.image) || other.image == _this.image)&&(identical(other.score, _this.score) || other.score == _this.score)&&(identical(other.desc, _this.desc) || other.desc == _this.desc));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HomeBanner;
  return Object.hash(runtimeType,_this.id,_this.videoId,_this.title,_this.image,_this.score,_this.desc);
}

@override
String toString() {
  final _this = this as HomeBanner;
  return 'HomeBanner(id: ${_this.id}, videoId: ${_this.videoId}, title: ${_this.title}, image: ${_this.image}, score: ${_this.score}, desc: ${_this.desc})';
}


}

/// @nodoc
abstract mixin class $HomeBannerCopyWith<$Res>  {
  factory $HomeBannerCopyWith(HomeBanner value, $Res Function(HomeBanner) _then) = _$HomeBannerCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id,@JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,@JsonKey(name: 'title') String title,@JsonKey(name: 'image') String? image,@JsonKey(name: 'score', fromJson: doubleFromJson) double? score,@JsonKey(name: 'desc') String? desc
});




}
/// @nodoc
class _$HomeBannerCopyWithImpl<$Res>
    implements $HomeBannerCopyWith<$Res> {
  _$HomeBannerCopyWithImpl(this._self, this._then);

  final HomeBanner _self;
  final $Res Function(HomeBanner) _then;

/// Create a copy of HomeBanner
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? videoId = freezed,Object? title = null,Object? image = freezed,Object? score = freezed,Object? desc = freezed,}) {
  return _then(HomeBanner(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,videoId: freezed == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeBanner].
extension HomeBannerPatterns on HomeBanner {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeBanner value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeBanner() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeBanner value)  $default,){
final _that = this;
switch (_that) {
case _HomeBanner():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeBanner value)?  $default,){
final _that = this;
switch (_that) {
case _HomeBanner() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(name: 'title')  String title, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'score', fromJson: doubleFromJson)  double? score, @JsonKey(name: 'desc')  String? desc)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeBanner() when $default != null:
return $default(_that.id,_that.videoId,_that.title,_that.image,_that.score,_that.desc);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(name: 'title')  String title, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'score', fromJson: doubleFromJson)  double? score, @JsonKey(name: 'desc')  String? desc)  $default,) {final _that = this;
switch (_that) {
case _HomeBanner():
return $default(_that.id,_that.videoId,_that.title,_that.image,_that.score,_that.desc);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(name: 'title')  String title, @JsonKey(name: 'image')  String? image, @JsonKey(name: 'score', fromJson: doubleFromJson)  double? score, @JsonKey(name: 'desc')  String? desc)?  $default,) {final _that = this;
switch (_that) {
case _HomeBanner() when $default != null:
return $default(_that.id,_that.videoId,_that.title,_that.image,_that.score,_that.desc);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HomeBanner implements HomeBanner {
  const _HomeBanner({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, @JsonKey(name: 'video_id', fromJson: stringFromJson) this.videoId, @JsonKey(name: 'title') required this.title, @JsonKey(name: 'image') this.image, @JsonKey(name: 'score', fromJson: doubleFromJson) this.score, @JsonKey(name: 'desc') this.desc});
  factory _HomeBanner.fromJson(Map<String, dynamic> json) => _$HomeBannerFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override@JsonKey(name: 'video_id', fromJson: stringFromJson) final  String? videoId;
@override@JsonKey(name: 'title') final  String title;
@override@JsonKey(name: 'image') final  String? image;
@override@JsonKey(name: 'score', fromJson: doubleFromJson) final  double? score;
@override@JsonKey(name: 'desc') final  String? desc;

/// Create a copy of HomeBanner
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeBannerCopyWith<_HomeBanner> get copyWith => __$HomeBannerCopyWithImpl<_HomeBanner>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HomeBannerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeBanner&&(identical(other.id, id) || other.id == id)&&(identical(other.videoId, videoId) || other.videoId == videoId)&&(identical(other.title, title) || other.title == title)&&(identical(other.image, image) || other.image == image)&&(identical(other.score, score) || other.score == score)&&(identical(other.desc, desc) || other.desc == desc));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,videoId,title,image,score,desc);
}

@override
String toString() {
    return 'HomeBanner(id: $id, videoId: $videoId, title: $title, image: $image, score: $score, desc: $desc)';
}


}

/// @nodoc
abstract mixin class _$HomeBannerCopyWith<$Res> implements $HomeBannerCopyWith<$Res> {
  factory _$HomeBannerCopyWith(_HomeBanner value, $Res Function(_HomeBanner) _then) = __$HomeBannerCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id,@JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,@JsonKey(name: 'title') String title,@JsonKey(name: 'image') String? image,@JsonKey(name: 'score', fromJson: doubleFromJson) double? score,@JsonKey(name: 'desc') String? desc
});




}
/// @nodoc
class __$HomeBannerCopyWithImpl<$Res>
    implements _$HomeBannerCopyWith<$Res> {
  __$HomeBannerCopyWithImpl(this._self, this._then);

  final _HomeBanner _self;
  final $Res Function(_HomeBanner) _then;

/// Create a copy of HomeBanner
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? videoId = freezed,Object? title = null,Object? image = freezed,Object? score = freezed,Object? desc = freezed,}) {
  return _then(_HomeBanner(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,videoId: freezed == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,image: freezed == image ? _self.image : image // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CateRec {

@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? get cateId;@JsonKey(name: 'cate_name') String? get cateName;@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? get videos;
/// Create a copy of CateRec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CateRecCopyWith<CateRec> get copyWith => _$CateRecCopyWithImpl<CateRec>(this as CateRec, _$identity);

  /// Serializes this CateRec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CateRec;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CateRec&&(identical(other.cateId, _this.cateId) || other.cateId == _this.cateId)&&(identical(other.cateName, _this.cateName) || other.cateName == _this.cateName)&&const DeepCollectionEquality().equals(other.videos, _this.videos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CateRec;
  return Object.hash(runtimeType,_this.cateId,_this.cateName,const DeepCollectionEquality().hash(_this.videos));
}

@override
String toString() {
  final _this = this as CateRec;
  return 'CateRec(cateId: ${_this.cateId}, cateName: ${_this.cateName}, videos: ${_this.videos})';
}


}

/// @nodoc
abstract mixin class $CateRecCopyWith<$Res>  {
  factory $CateRecCopyWith(CateRec value, $Res Function(CateRec) _then) = _$CateRecCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,@JsonKey(name: 'cate_name') String? cateName,@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? videos
});




}
/// @nodoc
class _$CateRecCopyWithImpl<$Res>
    implements $CateRecCopyWith<$Res> {
  _$CateRecCopyWithImpl(this._self, this._then);

  final CateRec _self;
  final $Res Function(CateRec) _then;

/// Create a copy of CateRec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cateId = freezed,Object? cateName = freezed,Object? videos = freezed,}) {
  return _then(CateRec(
cateId: freezed == cateId ? _self.cateId : cateId // ignore: cast_nullable_to_non_nullable
as String?,cateName: freezed == cateName ? _self.cateName : cateName // ignore: cast_nullable_to_non_nullable
as String?,videos: freezed == videos ? _self.videos : videos // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}

}


/// Adds pattern-matching-related methods to [CateRec].
extension CateRecPatterns on CateRec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CateRec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CateRec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CateRec value)  $default,){
final _that = this;
switch (_that) {
case _CateRec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CateRec value)?  $default,){
final _that = this;
switch (_that) {
case _CateRec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CateRec() when $default != null:
return $default(_that.cateId,_that.cateName,_that.videos);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos)  $default,) {final _that = this;
switch (_that) {
case _CateRec():
return $default(_that.cateId,_that.cateName,_that.videos);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'cate_id', fromJson: stringFromJson)  String? cateId, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos)?  $default,) {final _that = this;
switch (_that) {
case _CateRec() when $default != null:
return $default(_that.cateId,_that.cateName,_that.videos);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CateRec implements CateRec {
  const _CateRec({@JsonKey(name: 'cate_id', fromJson: stringFromJson) this.cateId, @JsonKey(name: 'cate_name') this.cateName, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos}): _videos = videos;
  factory _CateRec.fromJson(Map<String, dynamic> json) => _$CateRecFromJson(json);

@override@JsonKey(name: 'cate_id', fromJson: stringFromJson) final  String? cateId;
@override@JsonKey(name: 'cate_name') final  String? cateName;
 final  List<VideoCard>? _videos;
@override@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? get videos {
  final value = _videos;
  if (value == null) return null;
  if (_videos is EqualUnmodifiableListView) return _videos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of CateRec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CateRecCopyWith<_CateRec> get copyWith => __$CateRecCopyWithImpl<_CateRec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CateRecToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CateRec&&(identical(other.cateId, cateId) || other.cateId == cateId)&&(identical(other.cateName, cateName) || other.cateName == cateName)&&const DeepCollectionEquality().equals(other.videos, _videos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,cateId,cateName,const DeepCollectionEquality().hash(_videos));
}

@override
String toString() {
    return 'CateRec(cateId: $cateId, cateName: $cateName, videos: $videos)';
}


}

/// @nodoc
abstract mixin class _$CateRecCopyWith<$Res> implements $CateRecCopyWith<$Res> {
  factory _$CateRecCopyWith(_CateRec value, $Res Function(_CateRec) _then) = __$CateRecCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'cate_id', fromJson: stringFromJson) String? cateId,@JsonKey(name: 'cate_name') String? cateName,@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? videos
});




}
/// @nodoc
class __$CateRecCopyWithImpl<$Res>
    implements _$CateRecCopyWith<$Res> {
  __$CateRecCopyWithImpl(this._self, this._then);

  final _CateRec _self;
  final $Res Function(_CateRec) _then;

/// Create a copy of CateRec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cateId = freezed,Object? cateName = freezed,Object? videos = freezed,}) {
  return _then(_CateRec(
cateId: freezed == cateId ? _self.cateId : cateId // ignore: cast_nullable_to_non_nullable
as String?,cateName: freezed == cateName ? _self.cateName : cateName // ignore: cast_nullable_to_non_nullable
as String?,videos: freezed == videos ? _self._videos : videos // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}


}


/// @nodoc
mixin _$TopicLite {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get title; String? get slug; String? get cover; String? get intro;@JsonKey(name: 'video_count', fromJson: intFromJson) int? get videoCount;
/// Create a copy of TopicLite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TopicLiteCopyWith<TopicLite> get copyWith => _$TopicLiteCopyWithImpl<TopicLite>(this as TopicLite, _$identity);

  /// Serializes this TopicLite to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TopicLite;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TopicLite&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.slug, _this.slug) || other.slug == _this.slug)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.intro, _this.intro) || other.intro == _this.intro)&&(identical(other.videoCount, _this.videoCount) || other.videoCount == _this.videoCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TopicLite;
  return Object.hash(runtimeType,_this.id,_this.title,_this.slug,_this.cover,_this.intro,_this.videoCount);
}

@override
String toString() {
  final _this = this as TopicLite;
  return 'TopicLite(id: ${_this.id}, title: ${_this.title}, slug: ${_this.slug}, cover: ${_this.cover}, intro: ${_this.intro}, videoCount: ${_this.videoCount})';
}


}

/// @nodoc
abstract mixin class $TopicLiteCopyWith<$Res>  {
  factory $TopicLiteCopyWith(TopicLite value, $Res Function(TopicLite) _then) = _$TopicLiteCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title, String? slug, String? cover, String? intro,@JsonKey(name: 'video_count', fromJson: intFromJson) int? videoCount
});




}
/// @nodoc
class _$TopicLiteCopyWithImpl<$Res>
    implements $TopicLiteCopyWith<$Res> {
  _$TopicLiteCopyWithImpl(this._self, this._then);

  final TopicLite _self;
  final $Res Function(TopicLite) _then;

/// Create a copy of TopicLite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? slug = freezed,Object? cover = freezed,Object? intro = freezed,Object? videoCount = freezed,}) {
  return _then(TopicLite(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,slug: freezed == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as String?,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [TopicLite].
extension TopicLitePatterns on TopicLite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TopicLite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TopicLite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TopicLite value)  $default,){
final _that = this;
switch (_that) {
case _TopicLite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TopicLite value)?  $default,){
final _that = this;
switch (_that) {
case _TopicLite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? slug,  String? cover,  String? intro, @JsonKey(name: 'video_count', fromJson: intFromJson)  int? videoCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TopicLite() when $default != null:
return $default(_that.id,_that.title,_that.slug,_that.cover,_that.intro,_that.videoCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? slug,  String? cover,  String? intro, @JsonKey(name: 'video_count', fromJson: intFromJson)  int? videoCount)  $default,) {final _that = this;
switch (_that) {
case _TopicLite():
return $default(_that.id,_that.title,_that.slug,_that.cover,_that.intro,_that.videoCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? slug,  String? cover,  String? intro, @JsonKey(name: 'video_count', fromJson: intFromJson)  int? videoCount)?  $default,) {final _that = this;
switch (_that) {
case _TopicLite() when $default != null:
return $default(_that.id,_that.title,_that.slug,_that.cover,_that.intro,_that.videoCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TopicLite implements TopicLite {
  const _TopicLite({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.title, this.slug, this.cover, this.intro, @JsonKey(name: 'video_count', fromJson: intFromJson) this.videoCount});
  factory _TopicLite.fromJson(Map<String, dynamic> json) => _$TopicLiteFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String title;
@override final  String? slug;
@override final  String? cover;
@override final  String? intro;
@override@JsonKey(name: 'video_count', fromJson: intFromJson) final  int? videoCount;

/// Create a copy of TopicLite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TopicLiteCopyWith<_TopicLite> get copyWith => __$TopicLiteCopyWithImpl<_TopicLite>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TopicLiteToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TopicLite&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.intro, intro) || other.intro == intro)&&(identical(other.videoCount, videoCount) || other.videoCount == videoCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,slug,cover,intro,videoCount);
}

@override
String toString() {
    return 'TopicLite(id: $id, title: $title, slug: $slug, cover: $cover, intro: $intro, videoCount: $videoCount)';
}


}

/// @nodoc
abstract mixin class _$TopicLiteCopyWith<$Res> implements $TopicLiteCopyWith<$Res> {
  factory _$TopicLiteCopyWith(_TopicLite value, $Res Function(_TopicLite) _then) = __$TopicLiteCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title, String? slug, String? cover, String? intro,@JsonKey(name: 'video_count', fromJson: intFromJson) int? videoCount
});




}
/// @nodoc
class __$TopicLiteCopyWithImpl<$Res>
    implements _$TopicLiteCopyWith<$Res> {
  __$TopicLiteCopyWithImpl(this._self, this._then);

  final _TopicLite _self;
  final $Res Function(_TopicLite) _then;

/// Create a copy of TopicLite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? slug = freezed,Object? cover = freezed,Object? intro = freezed,Object? videoCount = freezed,}) {
  return _then(_TopicLite(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,slug: freezed == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as String?,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$HomeData {

@JsonKey(name: 'banners', defaultValue: <HomeBanner>[]) List<HomeBanner>? get banners;@JsonKey(name: 'featured', defaultValue: <VideoCard>[]) List<VideoCard>? get featured;@JsonKey(name: 'latest', defaultValue: <VideoCard>[]) List<VideoCard>? get latest;@JsonKey(name: 'cate_rec', defaultValue: <CateRec>[]) List<CateRec>? get cateRec;@JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[]) List<TopicLite>? get topicRec;@JsonKey(name: 'original', defaultValue: <VideoCard>[]) List<VideoCard>? get original;@JsonKey(name: 'hot', defaultValue: <VideoCard>[]) List<VideoCard>? get hot;
/// Create a copy of HomeData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HomeDataCopyWith<HomeData> get copyWith => _$HomeDataCopyWithImpl<HomeData>(this as HomeData, _$identity);

  /// Serializes this HomeData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HomeData;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeData&&const DeepCollectionEquality().equals(other.banners, _this.banners)&&const DeepCollectionEquality().equals(other.featured, _this.featured)&&const DeepCollectionEquality().equals(other.latest, _this.latest)&&const DeepCollectionEquality().equals(other.cateRec, _this.cateRec)&&const DeepCollectionEquality().equals(other.topicRec, _this.topicRec)&&const DeepCollectionEquality().equals(other.original, _this.original)&&const DeepCollectionEquality().equals(other.hot, _this.hot));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HomeData;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.banners),const DeepCollectionEquality().hash(_this.featured),const DeepCollectionEquality().hash(_this.latest),const DeepCollectionEquality().hash(_this.cateRec),const DeepCollectionEquality().hash(_this.topicRec),const DeepCollectionEquality().hash(_this.original),const DeepCollectionEquality().hash(_this.hot));
}

@override
String toString() {
  final _this = this as HomeData;
  return 'HomeData(banners: ${_this.banners}, featured: ${_this.featured}, latest: ${_this.latest}, cateRec: ${_this.cateRec}, topicRec: ${_this.topicRec}, original: ${_this.original}, hot: ${_this.hot})';
}


}

/// @nodoc
abstract mixin class $HomeDataCopyWith<$Res>  {
  factory $HomeDataCopyWith(HomeData value, $Res Function(HomeData) _then) = _$HomeDataCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'banners', defaultValue: <HomeBanner>[]) List<HomeBanner>? banners,@JsonKey(name: 'featured', defaultValue: <VideoCard>[]) List<VideoCard>? featured,@JsonKey(name: 'latest', defaultValue: <VideoCard>[]) List<VideoCard>? latest,@JsonKey(name: 'cate_rec', defaultValue: <CateRec>[]) List<CateRec>? cateRec,@JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[]) List<TopicLite>? topicRec,@JsonKey(name: 'original', defaultValue: <VideoCard>[]) List<VideoCard>? original,@JsonKey(name: 'hot', defaultValue: <VideoCard>[]) List<VideoCard>? hot
});




}
/// @nodoc
class _$HomeDataCopyWithImpl<$Res>
    implements $HomeDataCopyWith<$Res> {
  _$HomeDataCopyWithImpl(this._self, this._then);

  final HomeData _self;
  final $Res Function(HomeData) _then;

/// Create a copy of HomeData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? banners = freezed,Object? featured = freezed,Object? latest = freezed,Object? cateRec = freezed,Object? topicRec = freezed,Object? original = freezed,Object? hot = freezed,}) {
  return _then(HomeData(
banners: freezed == banners ? _self.banners : banners // ignore: cast_nullable_to_non_nullable
as List<HomeBanner>?,featured: freezed == featured ? _self.featured : featured // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,latest: freezed == latest ? _self.latest : latest // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,cateRec: freezed == cateRec ? _self.cateRec : cateRec // ignore: cast_nullable_to_non_nullable
as List<CateRec>?,topicRec: freezed == topicRec ? _self.topicRec : topicRec // ignore: cast_nullable_to_non_nullable
as List<TopicLite>?,original: freezed == original ? _self.original : original // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}

}


/// Adds pattern-matching-related methods to [HomeData].
extension HomeDataPatterns on HomeData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HomeData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HomeData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HomeData value)  $default,){
final _that = this;
switch (_that) {
case _HomeData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HomeData value)?  $default,){
final _that = this;
switch (_that) {
case _HomeData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'banners', defaultValue: <HomeBanner>[])  List<HomeBanner>? banners, @JsonKey(name: 'featured', defaultValue: <VideoCard>[])  List<VideoCard>? featured, @JsonKey(name: 'latest', defaultValue: <VideoCard>[])  List<VideoCard>? latest, @JsonKey(name: 'cate_rec', defaultValue: <CateRec>[])  List<CateRec>? cateRec, @JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[])  List<TopicLite>? topicRec, @JsonKey(name: 'original', defaultValue: <VideoCard>[])  List<VideoCard>? original, @JsonKey(name: 'hot', defaultValue: <VideoCard>[])  List<VideoCard>? hot)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HomeData() when $default != null:
return $default(_that.banners,_that.featured,_that.latest,_that.cateRec,_that.topicRec,_that.original,_that.hot);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'banners', defaultValue: <HomeBanner>[])  List<HomeBanner>? banners, @JsonKey(name: 'featured', defaultValue: <VideoCard>[])  List<VideoCard>? featured, @JsonKey(name: 'latest', defaultValue: <VideoCard>[])  List<VideoCard>? latest, @JsonKey(name: 'cate_rec', defaultValue: <CateRec>[])  List<CateRec>? cateRec, @JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[])  List<TopicLite>? topicRec, @JsonKey(name: 'original', defaultValue: <VideoCard>[])  List<VideoCard>? original, @JsonKey(name: 'hot', defaultValue: <VideoCard>[])  List<VideoCard>? hot)  $default,) {final _that = this;
switch (_that) {
case _HomeData():
return $default(_that.banners,_that.featured,_that.latest,_that.cateRec,_that.topicRec,_that.original,_that.hot);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'banners', defaultValue: <HomeBanner>[])  List<HomeBanner>? banners, @JsonKey(name: 'featured', defaultValue: <VideoCard>[])  List<VideoCard>? featured, @JsonKey(name: 'latest', defaultValue: <VideoCard>[])  List<VideoCard>? latest, @JsonKey(name: 'cate_rec', defaultValue: <CateRec>[])  List<CateRec>? cateRec, @JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[])  List<TopicLite>? topicRec, @JsonKey(name: 'original', defaultValue: <VideoCard>[])  List<VideoCard>? original, @JsonKey(name: 'hot', defaultValue: <VideoCard>[])  List<VideoCard>? hot)?  $default,) {final _that = this;
switch (_that) {
case _HomeData() when $default != null:
return $default(_that.banners,_that.featured,_that.latest,_that.cateRec,_that.topicRec,_that.original,_that.hot);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HomeData implements HomeData {
  const _HomeData({@JsonKey(name: 'banners', defaultValue: <HomeBanner>[])  List<HomeBanner>? banners, @JsonKey(name: 'featured', defaultValue: <VideoCard>[])  List<VideoCard>? featured, @JsonKey(name: 'latest', defaultValue: <VideoCard>[])  List<VideoCard>? latest, @JsonKey(name: 'cate_rec', defaultValue: <CateRec>[])  List<CateRec>? cateRec, @JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[])  List<TopicLite>? topicRec, @JsonKey(name: 'original', defaultValue: <VideoCard>[])  List<VideoCard>? original, @JsonKey(name: 'hot', defaultValue: <VideoCard>[])  List<VideoCard>? hot}): _banners = banners,_featured = featured,_latest = latest,_cateRec = cateRec,_topicRec = topicRec,_original = original,_hot = hot;
  factory _HomeData.fromJson(Map<String, dynamic> json) => _$HomeDataFromJson(json);

 final  List<HomeBanner>? _banners;
@override@JsonKey(name: 'banners', defaultValue: <HomeBanner>[]) List<HomeBanner>? get banners {
  final value = _banners;
  if (value == null) return null;
  if (_banners is EqualUnmodifiableListView) return _banners;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<VideoCard>? _featured;
@override@JsonKey(name: 'featured', defaultValue: <VideoCard>[]) List<VideoCard>? get featured {
  final value = _featured;
  if (value == null) return null;
  if (_featured is EqualUnmodifiableListView) return _featured;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<VideoCard>? _latest;
@override@JsonKey(name: 'latest', defaultValue: <VideoCard>[]) List<VideoCard>? get latest {
  final value = _latest;
  if (value == null) return null;
  if (_latest is EqualUnmodifiableListView) return _latest;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<CateRec>? _cateRec;
@override@JsonKey(name: 'cate_rec', defaultValue: <CateRec>[]) List<CateRec>? get cateRec {
  final value = _cateRec;
  if (value == null) return null;
  if (_cateRec is EqualUnmodifiableListView) return _cateRec;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<TopicLite>? _topicRec;
@override@JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[]) List<TopicLite>? get topicRec {
  final value = _topicRec;
  if (value == null) return null;
  if (_topicRec is EqualUnmodifiableListView) return _topicRec;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<VideoCard>? _original;
@override@JsonKey(name: 'original', defaultValue: <VideoCard>[]) List<VideoCard>? get original {
  final value = _original;
  if (value == null) return null;
  if (_original is EqualUnmodifiableListView) return _original;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<VideoCard>? _hot;
@override@JsonKey(name: 'hot', defaultValue: <VideoCard>[]) List<VideoCard>? get hot {
  final value = _hot;
  if (value == null) return null;
  if (_hot is EqualUnmodifiableListView) return _hot;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of HomeData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HomeDataCopyWith<_HomeData> get copyWith => __$HomeDataCopyWithImpl<_HomeData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HomeDataToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HomeData&&const DeepCollectionEquality().equals(other.banners, _banners)&&const DeepCollectionEquality().equals(other.featured, _featured)&&const DeepCollectionEquality().equals(other.latest, _latest)&&const DeepCollectionEquality().equals(other.cateRec, _cateRec)&&const DeepCollectionEquality().equals(other.topicRec, _topicRec)&&const DeepCollectionEquality().equals(other.original, _original)&&const DeepCollectionEquality().equals(other.hot, _hot));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_banners),const DeepCollectionEquality().hash(_featured),const DeepCollectionEquality().hash(_latest),const DeepCollectionEquality().hash(_cateRec),const DeepCollectionEquality().hash(_topicRec),const DeepCollectionEquality().hash(_original),const DeepCollectionEquality().hash(_hot));
}

@override
String toString() {
    return 'HomeData(banners: $banners, featured: $featured, latest: $latest, cateRec: $cateRec, topicRec: $topicRec, original: $original, hot: $hot)';
}


}

/// @nodoc
abstract mixin class _$HomeDataCopyWith<$Res> implements $HomeDataCopyWith<$Res> {
  factory _$HomeDataCopyWith(_HomeData value, $Res Function(_HomeData) _then) = __$HomeDataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'banners', defaultValue: <HomeBanner>[]) List<HomeBanner>? banners,@JsonKey(name: 'featured', defaultValue: <VideoCard>[]) List<VideoCard>? featured,@JsonKey(name: 'latest', defaultValue: <VideoCard>[]) List<VideoCard>? latest,@JsonKey(name: 'cate_rec', defaultValue: <CateRec>[]) List<CateRec>? cateRec,@JsonKey(name: 'topic_rec', defaultValue: <TopicLite>[]) List<TopicLite>? topicRec,@JsonKey(name: 'original', defaultValue: <VideoCard>[]) List<VideoCard>? original,@JsonKey(name: 'hot', defaultValue: <VideoCard>[]) List<VideoCard>? hot
});




}
/// @nodoc
class __$HomeDataCopyWithImpl<$Res>
    implements _$HomeDataCopyWith<$Res> {
  __$HomeDataCopyWithImpl(this._self, this._then);

  final _HomeData _self;
  final $Res Function(_HomeData) _then;

/// Create a copy of HomeData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? banners = freezed,Object? featured = freezed,Object? latest = freezed,Object? cateRec = freezed,Object? topicRec = freezed,Object? original = freezed,Object? hot = freezed,}) {
  return _then(_HomeData(
banners: freezed == banners ? _self._banners : banners // ignore: cast_nullable_to_non_nullable
as List<HomeBanner>?,featured: freezed == featured ? _self._featured : featured // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,latest: freezed == latest ? _self._latest : latest // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,cateRec: freezed == cateRec ? _self._cateRec : cateRec // ignore: cast_nullable_to_non_nullable
as List<CateRec>?,topicRec: freezed == topicRec ? _self._topicRec : topicRec // ignore: cast_nullable_to_non_nullable
as List<TopicLite>?,original: freezed == original ? _self._original : original // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,hot: freezed == hot ? _self._hot : hot // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}


}


/// @nodoc
mixin _$CategoryItem {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get name; String get route;
/// Create a copy of CategoryItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CategoryItemCopyWith<CategoryItem> get copyWith => _$CategoryItemCopyWithImpl<CategoryItem>(this as CategoryItem, _$identity);

  /// Serializes this CategoryItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CategoryItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CategoryItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.route, _this.route) || other.route == _this.route));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CategoryItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.route);
}

@override
String toString() {
  final _this = this as CategoryItem;
  return 'CategoryItem(id: ${_this.id}, name: ${_this.name}, route: ${_this.route})';
}


}

/// @nodoc
abstract mixin class $CategoryItemCopyWith<$Res>  {
  factory $CategoryItemCopyWith(CategoryItem value, $Res Function(CategoryItem) _then) = _$CategoryItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String name, String route
});




}
/// @nodoc
class _$CategoryItemCopyWithImpl<$Res>
    implements $CategoryItemCopyWith<$Res> {
  _$CategoryItemCopyWithImpl(this._self, this._then);

  final CategoryItem _self;
  final $Res Function(CategoryItem) _then;

/// Create a copy of CategoryItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? route = null,}) {
  return _then(CategoryItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,route: null == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CategoryItem].
extension CategoryItemPatterns on CategoryItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CategoryItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CategoryItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CategoryItem value)  $default,){
final _that = this;
switch (_that) {
case _CategoryItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CategoryItem value)?  $default,){
final _that = this;
switch (_that) {
case _CategoryItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String name,  String route)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CategoryItem() when $default != null:
return $default(_that.id,_that.name,_that.route);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String name,  String route)  $default,) {final _that = this;
switch (_that) {
case _CategoryItem():
return $default(_that.id,_that.name,_that.route);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String name,  String route)?  $default,) {final _that = this;
switch (_that) {
case _CategoryItem() when $default != null:
return $default(_that.id,_that.name,_that.route);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CategoryItem implements CategoryItem {
  const _CategoryItem({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.name, required this.route});
  factory _CategoryItem.fromJson(Map<String, dynamic> json) => _$CategoryItemFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String name;
@override final  String route;

/// Create a copy of CategoryItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CategoryItemCopyWith<_CategoryItem> get copyWith => __$CategoryItemCopyWithImpl<_CategoryItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CategoryItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CategoryItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.route, route) || other.route == route));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,route);
}

@override
String toString() {
    return 'CategoryItem(id: $id, name: $name, route: $route)';
}


}

/// @nodoc
abstract mixin class _$CategoryItemCopyWith<$Res> implements $CategoryItemCopyWith<$Res> {
  factory _$CategoryItemCopyWith(_CategoryItem value, $Res Function(_CategoryItem) _then) = __$CategoryItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String name, String route
});




}
/// @nodoc
class __$CategoryItemCopyWithImpl<$Res>
    implements _$CategoryItemCopyWith<$Res> {
  __$CategoryItemCopyWithImpl(this._self, this._then);

  final _CategoryItem _self;
  final $Res Function(_CategoryItem) _then;

/// Create a copy of CategoryItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? route = null,}) {
  return _then(_CategoryItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,route: null == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SortItem {

@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String get name;@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String get route;@JsonKey(fromJson: stringFromJson) String? get id;@JsonKey(fromJson: stringFromJson) String? get label;@JsonKey(fromJson: stringFromJson) String? get value;@JsonKey(fromJson: intFromJson) int? get order;
/// Create a copy of SortItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SortItemCopyWith<SortItem> get copyWith => _$SortItemCopyWithImpl<SortItem>(this as SortItem, _$identity);

  /// Serializes this SortItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SortItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SortItem&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.route, _this.route) || other.route == _this.route)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.order, _this.order) || other.order == _this.order));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SortItem;
  return Object.hash(runtimeType,_this.name,_this.route,_this.id,_this.label,_this.value,_this.order);
}

@override
String toString() {
  final _this = this as SortItem;
  return 'SortItem(name: ${_this.name}, route: ${_this.route}, id: ${_this.id}, label: ${_this.label}, value: ${_this.value}, order: ${_this.order})';
}


}

/// @nodoc
abstract mixin class $SortItemCopyWith<$Res>  {
  factory $SortItemCopyWith(SortItem value, $Res Function(SortItem) _then) = _$SortItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String name,@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String route,@JsonKey(fromJson: stringFromJson) String? id,@JsonKey(fromJson: stringFromJson) String? label,@JsonKey(fromJson: stringFromJson) String? value,@JsonKey(fromJson: intFromJson) int? order
});




}
/// @nodoc
class _$SortItemCopyWithImpl<$Res>
    implements $SortItemCopyWith<$Res> {
  _$SortItemCopyWithImpl(this._self, this._then);

  final SortItem _self;
  final $Res Function(SortItem) _then;

/// Create a copy of SortItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? route = null,Object? id = freezed,Object? label = freezed,Object? value = freezed,Object? order = freezed,}) {
  return _then(SortItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,route: null == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [SortItem].
extension SortItemPatterns on SortItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SortItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SortItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SortItem value)  $default,){
final _that = this;
switch (_that) {
case _SortItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SortItem value)?  $default,){
final _that = this;
switch (_that) {
case _SortItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String name, @JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String route, @JsonKey(fromJson: stringFromJson)  String? id, @JsonKey(fromJson: stringFromJson)  String? label, @JsonKey(fromJson: stringFromJson)  String? value, @JsonKey(fromJson: intFromJson)  int? order)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SortItem() when $default != null:
return $default(_that.name,_that.route,_that.id,_that.label,_that.value,_that.order);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String name, @JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String route, @JsonKey(fromJson: stringFromJson)  String? id, @JsonKey(fromJson: stringFromJson)  String? label, @JsonKey(fromJson: stringFromJson)  String? value, @JsonKey(fromJson: intFromJson)  int? order)  $default,) {final _that = this;
switch (_that) {
case _SortItem():
return $default(_that.name,_that.route,_that.id,_that.label,_that.value,_that.order);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String name, @JsonKey(fromJson: requiredStringFromJson, defaultValue: '')  String route, @JsonKey(fromJson: stringFromJson)  String? id, @JsonKey(fromJson: stringFromJson)  String? label, @JsonKey(fromJson: stringFromJson)  String? value, @JsonKey(fromJson: intFromJson)  int? order)?  $default,) {final _that = this;
switch (_that) {
case _SortItem() when $default != null:
return $default(_that.name,_that.route,_that.id,_that.label,_that.value,_that.order);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SortItem implements SortItem {
  const _SortItem({@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') required this.name, @JsonKey(fromJson: requiredStringFromJson, defaultValue: '') required this.route, @JsonKey(fromJson: stringFromJson) this.id, @JsonKey(fromJson: stringFromJson) this.label, @JsonKey(fromJson: stringFromJson) this.value, @JsonKey(fromJson: intFromJson) this.order});
  factory _SortItem.fromJson(Map<String, dynamic> json) => _$SortItemFromJson(json);

@override@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') final  String name;
@override@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') final  String route;
@override@JsonKey(fromJson: stringFromJson) final  String? id;
@override@JsonKey(fromJson: stringFromJson) final  String? label;
@override@JsonKey(fromJson: stringFromJson) final  String? value;
@override@JsonKey(fromJson: intFromJson) final  int? order;

/// Create a copy of SortItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SortItemCopyWith<_SortItem> get copyWith => __$SortItemCopyWithImpl<_SortItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SortItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SortItem&&(identical(other.name, name) || other.name == name)&&(identical(other.route, route) || other.route == route)&&(identical(other.id, id) || other.id == id)&&(identical(other.label, label) || other.label == label)&&(identical(other.value, value) || other.value == value)&&(identical(other.order, order) || other.order == order));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,route,id,label,value,order);
}

@override
String toString() {
    return 'SortItem(name: $name, route: $route, id: $id, label: $label, value: $value, order: $order)';
}


}

/// @nodoc
abstract mixin class _$SortItemCopyWith<$Res> implements $SortItemCopyWith<$Res> {
  factory _$SortItemCopyWith(_SortItem value, $Res Function(_SortItem) _then) = __$SortItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String name,@JsonKey(fromJson: requiredStringFromJson, defaultValue: '') String route,@JsonKey(fromJson: stringFromJson) String? id,@JsonKey(fromJson: stringFromJson) String? label,@JsonKey(fromJson: stringFromJson) String? value,@JsonKey(fromJson: intFromJson) int? order
});




}
/// @nodoc
class __$SortItemCopyWithImpl<$Res>
    implements _$SortItemCopyWith<$Res> {
  __$SortItemCopyWithImpl(this._self, this._then);

  final _SortItem _self;
  final $Res Function(_SortItem) _then;

/// Create a copy of SortItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? route = null,Object? id = freezed,Object? label = freezed,Object? value = freezed,Object? order = freezed,}) {
  return _then(_SortItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,route: null == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String,id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String?,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$RankItem {

@JsonKey(fromJson: intFromJson, defaultValue: 0) int get rank;@JsonKey(name: 'video_id', fromJson: requiredStringFromJson) String get videoId; String get title; String? get cover;@JsonKey(name: 'cate_name') String? get cateName;@JsonKey(name: 'episode_count', fromJson: intFromJson) int? get episodeCount;@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? get isFinished;@JsonKey(fromJson: doubleFromJson) double? get score;@JsonKey(fromJson: stringListFromJson) List<String>? get tags;@JsonKey(name: 'metric_label') String? get metricLabel;@JsonKey(name: 'metric_value') num? get metricValue;
/// Create a copy of RankItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RankItemCopyWith<RankItem> get copyWith => _$RankItemCopyWithImpl<RankItem>(this as RankItem, _$identity);

  /// Serializes this RankItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RankItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RankItem&&(identical(other.rank, _this.rank) || other.rank == _this.rank)&&(identical(other.videoId, _this.videoId) || other.videoId == _this.videoId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.cateName, _this.cateName) || other.cateName == _this.cateName)&&(identical(other.episodeCount, _this.episodeCount) || other.episodeCount == _this.episodeCount)&&(identical(other.isFinished, _this.isFinished) || other.isFinished == _this.isFinished)&&(identical(other.score, _this.score) || other.score == _this.score)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.metricLabel, _this.metricLabel) || other.metricLabel == _this.metricLabel)&&(identical(other.metricValue, _this.metricValue) || other.metricValue == _this.metricValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RankItem;
  return Object.hash(runtimeType,_this.rank,_this.videoId,_this.title,_this.cover,_this.cateName,_this.episodeCount,_this.isFinished,_this.score,const DeepCollectionEquality().hash(_this.tags),_this.metricLabel,_this.metricValue);
}

@override
String toString() {
  final _this = this as RankItem;
  return 'RankItem(rank: ${_this.rank}, videoId: ${_this.videoId}, title: ${_this.title}, cover: ${_this.cover}, cateName: ${_this.cateName}, episodeCount: ${_this.episodeCount}, isFinished: ${_this.isFinished}, score: ${_this.score}, tags: ${_this.tags}, metricLabel: ${_this.metricLabel}, metricValue: ${_this.metricValue})';
}


}

/// @nodoc
abstract mixin class $RankItemCopyWith<$Res>  {
  factory $RankItemCopyWith(RankItem value, $Res Function(RankItem) _then) = _$RankItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int rank,@JsonKey(name: 'video_id', fromJson: requiredStringFromJson) String videoId, String title, String? cover,@JsonKey(name: 'cate_name') String? cateName,@JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,@JsonKey(fromJson: doubleFromJson) double? score,@JsonKey(fromJson: stringListFromJson) List<String>? tags,@JsonKey(name: 'metric_label') String? metricLabel,@JsonKey(name: 'metric_value') num? metricValue
});




}
/// @nodoc
class _$RankItemCopyWithImpl<$Res>
    implements $RankItemCopyWith<$Res> {
  _$RankItemCopyWithImpl(this._self, this._then);

  final RankItem _self;
  final $Res Function(RankItem) _then;

/// Create a copy of RankItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rank = null,Object? videoId = null,Object? title = null,Object? cover = freezed,Object? cateName = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? score = freezed,Object? tags = freezed,Object? metricLabel = freezed,Object? metricValue = freezed,}) {
  return _then(RankItem(
rank: null == rank ? _self.rank : rank // ignore: cast_nullable_to_non_nullable
as int,videoId: null == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,cateName: freezed == cateName ? _self.cateName : cateName // ignore: cast_nullable_to_non_nullable
as String?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,metricLabel: freezed == metricLabel ? _self.metricLabel : metricLabel // ignore: cast_nullable_to_non_nullable
as String?,metricValue: freezed == metricValue ? _self.metricValue : metricValue // ignore: cast_nullable_to_non_nullable
as num?,
  ));
}

}


/// Adds pattern-matching-related methods to [RankItem].
extension RankItemPatterns on RankItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RankItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RankItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RankItem value)  $default,){
final _that = this;
switch (_that) {
case _RankItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RankItem value)?  $default,){
final _that = this;
switch (_that) {
case _RankItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int rank, @JsonKey(name: 'video_id', fromJson: requiredStringFromJson)  String videoId,  String title,  String? cover, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(name: 'metric_label')  String? metricLabel, @JsonKey(name: 'metric_value')  num? metricValue)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RankItem() when $default != null:
return $default(_that.rank,_that.videoId,_that.title,_that.cover,_that.cateName,_that.episodeCount,_that.isFinished,_that.score,_that.tags,_that.metricLabel,_that.metricValue);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int rank, @JsonKey(name: 'video_id', fromJson: requiredStringFromJson)  String videoId,  String title,  String? cover, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(name: 'metric_label')  String? metricLabel, @JsonKey(name: 'metric_value')  num? metricValue)  $default,) {final _that = this;
switch (_that) {
case _RankItem():
return $default(_that.rank,_that.videoId,_that.title,_that.cover,_that.cateName,_that.episodeCount,_that.isFinished,_that.score,_that.tags,_that.metricLabel,_that.metricValue);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int rank, @JsonKey(name: 'video_id', fromJson: requiredStringFromJson)  String videoId,  String title,  String? cover, @JsonKey(name: 'cate_name')  String? cateName, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(name: 'metric_label')  String? metricLabel, @JsonKey(name: 'metric_value')  num? metricValue)?  $default,) {final _that = this;
switch (_that) {
case _RankItem() when $default != null:
return $default(_that.rank,_that.videoId,_that.title,_that.cover,_that.cateName,_that.episodeCount,_that.isFinished,_that.score,_that.tags,_that.metricLabel,_that.metricValue);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RankItem implements RankItem {
  const _RankItem({@JsonKey(fromJson: intFromJson, defaultValue: 0) required this.rank, @JsonKey(name: 'video_id', fromJson: requiredStringFromJson) required this.videoId, required this.title, this.cover, @JsonKey(name: 'cate_name') this.cateName, @JsonKey(name: 'episode_count', fromJson: intFromJson) this.episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson) this.isFinished, @JsonKey(fromJson: doubleFromJson) this.score, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(name: 'metric_label') this.metricLabel, @JsonKey(name: 'metric_value') this.metricValue}): _tags = tags;
  factory _RankItem.fromJson(Map<String, dynamic> json) => _$RankItemFromJson(json);

@override@JsonKey(fromJson: intFromJson, defaultValue: 0) final  int rank;
@override@JsonKey(name: 'video_id', fromJson: requiredStringFromJson) final  String videoId;
@override final  String title;
@override final  String? cover;
@override@JsonKey(name: 'cate_name') final  String? cateName;
@override@JsonKey(name: 'episode_count', fromJson: intFromJson) final  int? episodeCount;
@override@JsonKey(name: 'is_finished', fromJson: boolFromJson) final  bool? isFinished;
@override@JsonKey(fromJson: doubleFromJson) final  double? score;
 final  List<String>? _tags;
@override@JsonKey(fromJson: stringListFromJson) List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: 'metric_label') final  String? metricLabel;
@override@JsonKey(name: 'metric_value') final  num? metricValue;

/// Create a copy of RankItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RankItemCopyWith<_RankItem> get copyWith => __$RankItemCopyWithImpl<_RankItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RankItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RankItem&&(identical(other.rank, rank) || other.rank == rank)&&(identical(other.videoId, videoId) || other.videoId == videoId)&&(identical(other.title, title) || other.title == title)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.cateName, cateName) || other.cateName == cateName)&&(identical(other.episodeCount, episodeCount) || other.episodeCount == episodeCount)&&(identical(other.isFinished, isFinished) || other.isFinished == isFinished)&&(identical(other.score, score) || other.score == score)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.metricLabel, metricLabel) || other.metricLabel == metricLabel)&&(identical(other.metricValue, metricValue) || other.metricValue == metricValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,rank,videoId,title,cover,cateName,episodeCount,isFinished,score,const DeepCollectionEquality().hash(_tags),metricLabel,metricValue);
}

@override
String toString() {
    return 'RankItem(rank: $rank, videoId: $videoId, title: $title, cover: $cover, cateName: $cateName, episodeCount: $episodeCount, isFinished: $isFinished, score: $score, tags: $tags, metricLabel: $metricLabel, metricValue: $metricValue)';
}


}

/// @nodoc
abstract mixin class _$RankItemCopyWith<$Res> implements $RankItemCopyWith<$Res> {
  factory _$RankItemCopyWith(_RankItem value, $Res Function(_RankItem) _then) = __$RankItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int rank,@JsonKey(name: 'video_id', fromJson: requiredStringFromJson) String videoId, String title, String? cover,@JsonKey(name: 'cate_name') String? cateName,@JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,@JsonKey(fromJson: doubleFromJson) double? score,@JsonKey(fromJson: stringListFromJson) List<String>? tags,@JsonKey(name: 'metric_label') String? metricLabel,@JsonKey(name: 'metric_value') num? metricValue
});




}
/// @nodoc
class __$RankItemCopyWithImpl<$Res>
    implements _$RankItemCopyWith<$Res> {
  __$RankItemCopyWithImpl(this._self, this._then);

  final _RankItem _self;
  final $Res Function(_RankItem) _then;

/// Create a copy of RankItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rank = null,Object? videoId = null,Object? title = null,Object? cover = freezed,Object? cateName = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? score = freezed,Object? tags = freezed,Object? metricLabel = freezed,Object? metricValue = freezed,}) {
  return _then(_RankItem(
rank: null == rank ? _self.rank : rank // ignore: cast_nullable_to_non_nullable
as int,videoId: null == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,cateName: freezed == cateName ? _self.cateName : cateName // ignore: cast_nullable_to_non_nullable
as String?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,metricLabel: freezed == metricLabel ? _self.metricLabel : metricLabel // ignore: cast_nullable_to_non_nullable
as String?,metricValue: freezed == metricValue ? _self.metricValue : metricValue // ignore: cast_nullable_to_non_nullable
as num?,
  ));
}


}


/// @nodoc
mixin _$EpisodeItem {

@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0) int get epNum; String? get title;@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? get durationSec;@JsonKey(name: 'status', fromJson: intFromJson) int? get status;
/// Create a copy of EpisodeItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EpisodeItemCopyWith<EpisodeItem> get copyWith => _$EpisodeItemCopyWithImpl<EpisodeItem>(this as EpisodeItem, _$identity);

  /// Serializes this EpisodeItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EpisodeItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EpisodeItem&&(identical(other.epNum, _this.epNum) || other.epNum == _this.epNum)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EpisodeItem;
  return Object.hash(runtimeType,_this.epNum,_this.title,_this.durationSec,_this.status);
}

@override
String toString() {
  final _this = this as EpisodeItem;
  return 'EpisodeItem(epNum: ${_this.epNum}, title: ${_this.title}, durationSec: ${_this.durationSec}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $EpisodeItemCopyWith<$Res>  {
  factory $EpisodeItemCopyWith(EpisodeItem value, $Res Function(EpisodeItem) _then) = _$EpisodeItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0) int epNum, String? title,@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? durationSec,@JsonKey(name: 'status', fromJson: intFromJson) int? status
});




}
/// @nodoc
class _$EpisodeItemCopyWithImpl<$Res>
    implements $EpisodeItemCopyWith<$Res> {
  _$EpisodeItemCopyWithImpl(this._self, this._then);

  final EpisodeItem _self;
  final $Res Function(EpisodeItem) _then;

/// Create a copy of EpisodeItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? epNum = null,Object? title = freezed,Object? durationSec = freezed,Object? status = freezed,}) {
  return _then(EpisodeItem(
epNum: null == epNum ? _self.epNum : epNum // ignore: cast_nullable_to_non_nullable
as int,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EpisodeItem].
extension EpisodeItemPatterns on EpisodeItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EpisodeItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EpisodeItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EpisodeItem value)  $default,){
final _that = this;
switch (_that) {
case _EpisodeItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EpisodeItem value)?  $default,){
final _that = this;
switch (_that) {
case _EpisodeItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0)  int epNum,  String? title, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'status', fromJson: intFromJson)  int? status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EpisodeItem() when $default != null:
return $default(_that.epNum,_that.title,_that.durationSec,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0)  int epNum,  String? title, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'status', fromJson: intFromJson)  int? status)  $default,) {final _that = this;
switch (_that) {
case _EpisodeItem():
return $default(_that.epNum,_that.title,_that.durationSec,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0)  int epNum,  String? title, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson)  int? durationSec, @JsonKey(name: 'status', fromJson: intFromJson)  int? status)?  $default,) {final _that = this;
switch (_that) {
case _EpisodeItem() when $default != null:
return $default(_that.epNum,_that.title,_that.durationSec,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EpisodeItem extends EpisodeItem {
  const _EpisodeItem({@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0) required this.epNum, this.title, @JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) this.durationSec, @JsonKey(name: 'status', fromJson: intFromJson) this.status}): super._();
  factory _EpisodeItem.fromJson(Map<String, dynamic> json) => _$EpisodeItemFromJson(json);

@override@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0) final  int epNum;
@override final  String? title;
@override@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) final  int? durationSec;
@override@JsonKey(name: 'status', fromJson: intFromJson) final  int? status;

/// Create a copy of EpisodeItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EpisodeItemCopyWith<_EpisodeItem> get copyWith => __$EpisodeItemCopyWithImpl<_EpisodeItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EpisodeItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EpisodeItem&&(identical(other.epNum, epNum) || other.epNum == epNum)&&(identical(other.title, title) || other.title == title)&&(identical(other.durationSec, durationSec) || other.durationSec == durationSec)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,epNum,title,durationSec,status);
}

@override
String toString() {
    return 'EpisodeItem(epNum: $epNum, title: $title, durationSec: $durationSec, status: $status)';
}


}

/// @nodoc
abstract mixin class _$EpisodeItemCopyWith<$Res> implements $EpisodeItemCopyWith<$Res> {
  factory _$EpisodeItemCopyWith(_EpisodeItem value, $Res Function(_EpisodeItem) _then) = __$EpisodeItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'ep_num', fromJson: intFromJson, defaultValue: 0) int epNum, String? title,@JsonKey(name: 'duration', fromJson: _durationFromJson, toJson: _durationToJson) int? durationSec,@JsonKey(name: 'status', fromJson: intFromJson) int? status
});




}
/// @nodoc
class __$EpisodeItemCopyWithImpl<$Res>
    implements _$EpisodeItemCopyWith<$Res> {
  __$EpisodeItemCopyWithImpl(this._self, this._then);

  final _EpisodeItem _self;
  final $Res Function(_EpisodeItem) _then;

/// Create a copy of EpisodeItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? epNum = null,Object? title = freezed,Object? durationSec = freezed,Object? status = freezed,}) {
  return _then(_EpisodeItem(
epNum: null == epNum ? _self.epNum : epNum // ignore: cast_nullable_to_non_nullable
as int,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$VideoDetail {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get title; String? get description; String? get cover;@JsonKey(fromJson: doubleFromJson) double? get score;@JsonKey(name: 'episode_count', fromJson: intFromJson) int? get episodeCount;@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? get isFinished;@JsonKey(fromJson: stringListFromJson) List<String>? get tags;@JsonKey(fromJson: intFromJson) int? get hot;@JsonKey(fromJson: intFromJson) int? get like;@JsonKey(fromJson: intFromJson) int? get collect;@JsonKey(name: 'comment_count', fromJson: intFromJson) int? get commentCount;@JsonKey(fromJson: boolFromJson) bool? get liked;@JsonKey(fromJson: boolFromJson) bool? get collected;@JsonKey(name: 'author_id', fromJson: intFromJson) int? get authorId;@JsonKey(name: 'author_name') String? get authorName;@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? get authorAvatar;@JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[]) List<EpisodeItem>? get episodes;
/// Create a copy of VideoDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VideoDetailCopyWith<VideoDetail> get copyWith => _$VideoDetailCopyWithImpl<VideoDetail>(this as VideoDetail, _$identity);

  /// Serializes this VideoDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VideoDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VideoDetail&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.score, _this.score) || other.score == _this.score)&&(identical(other.episodeCount, _this.episodeCount) || other.episodeCount == _this.episodeCount)&&(identical(other.isFinished, _this.isFinished) || other.isFinished == _this.isFinished)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.hot, _this.hot) || other.hot == _this.hot)&&(identical(other.like, _this.like) || other.like == _this.like)&&(identical(other.collect, _this.collect) || other.collect == _this.collect)&&(identical(other.commentCount, _this.commentCount) || other.commentCount == _this.commentCount)&&(identical(other.liked, _this.liked) || other.liked == _this.liked)&&(identical(other.collected, _this.collected) || other.collected == _this.collected)&&(identical(other.authorId, _this.authorId) || other.authorId == _this.authorId)&&(identical(other.authorName, _this.authorName) || other.authorName == _this.authorName)&&(identical(other.authorAvatar, _this.authorAvatar) || other.authorAvatar == _this.authorAvatar)&&const DeepCollectionEquality().equals(other.episodes, _this.episodes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VideoDetail;
  return Object.hash(runtimeType,_this.id,_this.title,_this.description,_this.cover,_this.score,_this.episodeCount,_this.isFinished,const DeepCollectionEquality().hash(_this.tags),_this.hot,_this.like,_this.collect,_this.commentCount,_this.liked,_this.collected,_this.authorId,_this.authorName,_this.authorAvatar,const DeepCollectionEquality().hash(_this.episodes));
}

@override
String toString() {
  final _this = this as VideoDetail;
  return 'VideoDetail(id: ${_this.id}, title: ${_this.title}, description: ${_this.description}, cover: ${_this.cover}, score: ${_this.score}, episodeCount: ${_this.episodeCount}, isFinished: ${_this.isFinished}, tags: ${_this.tags}, hot: ${_this.hot}, like: ${_this.like}, collect: ${_this.collect}, commentCount: ${_this.commentCount}, liked: ${_this.liked}, collected: ${_this.collected}, authorId: ${_this.authorId}, authorName: ${_this.authorName}, authorAvatar: ${_this.authorAvatar}, episodes: ${_this.episodes})';
}


}

/// @nodoc
abstract mixin class $VideoDetailCopyWith<$Res>  {
  factory $VideoDetailCopyWith(VideoDetail value, $Res Function(VideoDetail) _then) = _$VideoDetailCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title, String? description, String? cover,@JsonKey(fromJson: doubleFromJson) double? score,@JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,@JsonKey(fromJson: stringListFromJson) List<String>? tags,@JsonKey(fromJson: intFromJson) int? hot,@JsonKey(fromJson: intFromJson) int? like,@JsonKey(fromJson: intFromJson) int? collect,@JsonKey(name: 'comment_count', fromJson: intFromJson) int? commentCount,@JsonKey(fromJson: boolFromJson) bool? liked,@JsonKey(fromJson: boolFromJson) bool? collected,@JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,@JsonKey(name: 'author_name') String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar,@JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[]) List<EpisodeItem>? episodes
});




}
/// @nodoc
class _$VideoDetailCopyWithImpl<$Res>
    implements $VideoDetailCopyWith<$Res> {
  _$VideoDetailCopyWithImpl(this._self, this._then);

  final VideoDetail _self;
  final $Res Function(VideoDetail) _then;

/// Create a copy of VideoDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? description = freezed,Object? cover = freezed,Object? score = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? tags = freezed,Object? hot = freezed,Object? like = freezed,Object? collect = freezed,Object? commentCount = freezed,Object? liked = freezed,Object? collected = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,Object? episodes = freezed,}) {
  return _then(VideoDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,like: freezed == like ? _self.like : like // ignore: cast_nullable_to_non_nullable
as int?,collect: freezed == collect ? _self.collect : collect // ignore: cast_nullable_to_non_nullable
as int?,commentCount: freezed == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,collected: freezed == collected ? _self.collected : collected // ignore: cast_nullable_to_non_nullable
as bool?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,episodes: freezed == episodes ? _self.episodes : episodes // ignore: cast_nullable_to_non_nullable
as List<EpisodeItem>?,
  ));
}

}


/// Adds pattern-matching-related methods to [VideoDetail].
extension VideoDetailPatterns on VideoDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VideoDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VideoDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VideoDetail value)  $default,){
final _that = this;
switch (_that) {
case _VideoDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VideoDetail value)?  $default,){
final _that = this;
switch (_that) {
case _VideoDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? description,  String? cover, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(fromJson: intFromJson)  int? hot, @JsonKey(fromJson: intFromJson)  int? like, @JsonKey(fromJson: intFromJson)  int? collect, @JsonKey(name: 'comment_count', fromJson: intFromJson)  int? commentCount, @JsonKey(fromJson: boolFromJson)  bool? liked, @JsonKey(fromJson: boolFromJson)  bool? collected, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name')  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar, @JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[])  List<EpisodeItem>? episodes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VideoDetail() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.cover,_that.score,_that.episodeCount,_that.isFinished,_that.tags,_that.hot,_that.like,_that.collect,_that.commentCount,_that.liked,_that.collected,_that.authorId,_that.authorName,_that.authorAvatar,_that.episodes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? description,  String? cover, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(fromJson: intFromJson)  int? hot, @JsonKey(fromJson: intFromJson)  int? like, @JsonKey(fromJson: intFromJson)  int? collect, @JsonKey(name: 'comment_count', fromJson: intFromJson)  int? commentCount, @JsonKey(fromJson: boolFromJson)  bool? liked, @JsonKey(fromJson: boolFromJson)  bool? collected, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name')  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar, @JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[])  List<EpisodeItem>? episodes)  $default,) {final _that = this;
switch (_that) {
case _VideoDetail():
return $default(_that.id,_that.title,_that.description,_that.cover,_that.score,_that.episodeCount,_that.isFinished,_that.tags,_that.hot,_that.like,_that.collect,_that.commentCount,_that.liked,_that.collected,_that.authorId,_that.authorName,_that.authorAvatar,_that.episodes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title,  String? description,  String? cover, @JsonKey(fromJson: doubleFromJson)  double? score, @JsonKey(name: 'episode_count', fromJson: intFromJson)  int? episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson)  bool? isFinished, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(fromJson: intFromJson)  int? hot, @JsonKey(fromJson: intFromJson)  int? like, @JsonKey(fromJson: intFromJson)  int? collect, @JsonKey(name: 'comment_count', fromJson: intFromJson)  int? commentCount, @JsonKey(fromJson: boolFromJson)  bool? liked, @JsonKey(fromJson: boolFromJson)  bool? collected, @JsonKey(name: 'author_id', fromJson: intFromJson)  int? authorId, @JsonKey(name: 'author_name')  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar, @JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[])  List<EpisodeItem>? episodes)?  $default,) {final _that = this;
switch (_that) {
case _VideoDetail() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.cover,_that.score,_that.episodeCount,_that.isFinished,_that.tags,_that.hot,_that.like,_that.collect,_that.commentCount,_that.liked,_that.collected,_that.authorId,_that.authorName,_that.authorAvatar,_that.episodes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VideoDetail implements VideoDetail {
  const _VideoDetail({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.title, this.description, this.cover, @JsonKey(fromJson: doubleFromJson) this.score, @JsonKey(name: 'episode_count', fromJson: intFromJson) this.episodeCount, @JsonKey(name: 'is_finished', fromJson: boolFromJson) this.isFinished, @JsonKey(fromJson: stringListFromJson)  List<String>? tags, @JsonKey(fromJson: intFromJson) this.hot, @JsonKey(fromJson: intFromJson) this.like, @JsonKey(fromJson: intFromJson) this.collect, @JsonKey(name: 'comment_count', fromJson: intFromJson) this.commentCount, @JsonKey(fromJson: boolFromJson) this.liked, @JsonKey(fromJson: boolFromJson) this.collected, @JsonKey(name: 'author_id', fromJson: intFromJson) this.authorId, @JsonKey(name: 'author_name') this.authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson) this.authorAvatar, @JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[])  List<EpisodeItem>? episodes}): _tags = tags,_episodes = episodes;
  factory _VideoDetail.fromJson(Map<String, dynamic> json) => _$VideoDetailFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String title;
@override final  String? description;
@override final  String? cover;
@override@JsonKey(fromJson: doubleFromJson) final  double? score;
@override@JsonKey(name: 'episode_count', fromJson: intFromJson) final  int? episodeCount;
@override@JsonKey(name: 'is_finished', fromJson: boolFromJson) final  bool? isFinished;
 final  List<String>? _tags;
@override@JsonKey(fromJson: stringListFromJson) List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(fromJson: intFromJson) final  int? hot;
@override@JsonKey(fromJson: intFromJson) final  int? like;
@override@JsonKey(fromJson: intFromJson) final  int? collect;
@override@JsonKey(name: 'comment_count', fromJson: intFromJson) final  int? commentCount;
@override@JsonKey(fromJson: boolFromJson) final  bool? liked;
@override@JsonKey(fromJson: boolFromJson) final  bool? collected;
@override@JsonKey(name: 'author_id', fromJson: intFromJson) final  int? authorId;
@override@JsonKey(name: 'author_name') final  String? authorName;
@override@JsonKey(name: 'author_avatar', fromJson: stringFromJson) final  String? authorAvatar;
 final  List<EpisodeItem>? _episodes;
@override@JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[]) List<EpisodeItem>? get episodes {
  final value = _episodes;
  if (value == null) return null;
  if (_episodes is EqualUnmodifiableListView) return _episodes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of VideoDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VideoDetailCopyWith<_VideoDetail> get copyWith => __$VideoDetailCopyWithImpl<_VideoDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VideoDetailToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VideoDetail&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.score, score) || other.score == score)&&(identical(other.episodeCount, episodeCount) || other.episodeCount == episodeCount)&&(identical(other.isFinished, isFinished) || other.isFinished == isFinished)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.hot, hot) || other.hot == hot)&&(identical(other.like, like) || other.like == like)&&(identical(other.collect, collect) || other.collect == collect)&&(identical(other.commentCount, commentCount) || other.commentCount == commentCount)&&(identical(other.liked, liked) || other.liked == liked)&&(identical(other.collected, collected) || other.collected == collected)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.authorName, authorName) || other.authorName == authorName)&&(identical(other.authorAvatar, authorAvatar) || other.authorAvatar == authorAvatar)&&const DeepCollectionEquality().equals(other.episodes, _episodes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,description,cover,score,episodeCount,isFinished,const DeepCollectionEquality().hash(_tags),hot,like,collect,commentCount,liked,collected,authorId,authorName,authorAvatar,const DeepCollectionEquality().hash(_episodes));
}

@override
String toString() {
    return 'VideoDetail(id: $id, title: $title, description: $description, cover: $cover, score: $score, episodeCount: $episodeCount, isFinished: $isFinished, tags: $tags, hot: $hot, like: $like, collect: $collect, commentCount: $commentCount, liked: $liked, collected: $collected, authorId: $authorId, authorName: $authorName, authorAvatar: $authorAvatar, episodes: $episodes)';
}


}

/// @nodoc
abstract mixin class _$VideoDetailCopyWith<$Res> implements $VideoDetailCopyWith<$Res> {
  factory _$VideoDetailCopyWith(_VideoDetail value, $Res Function(_VideoDetail) _then) = __$VideoDetailCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title, String? description, String? cover,@JsonKey(fromJson: doubleFromJson) double? score,@JsonKey(name: 'episode_count', fromJson: intFromJson) int? episodeCount,@JsonKey(name: 'is_finished', fromJson: boolFromJson) bool? isFinished,@JsonKey(fromJson: stringListFromJson) List<String>? tags,@JsonKey(fromJson: intFromJson) int? hot,@JsonKey(fromJson: intFromJson) int? like,@JsonKey(fromJson: intFromJson) int? collect,@JsonKey(name: 'comment_count', fromJson: intFromJson) int? commentCount,@JsonKey(fromJson: boolFromJson) bool? liked,@JsonKey(fromJson: boolFromJson) bool? collected,@JsonKey(name: 'author_id', fromJson: intFromJson) int? authorId,@JsonKey(name: 'author_name') String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar,@JsonKey(name: 'episodes', defaultValue: <EpisodeItem>[]) List<EpisodeItem>? episodes
});




}
/// @nodoc
class __$VideoDetailCopyWithImpl<$Res>
    implements _$VideoDetailCopyWith<$Res> {
  __$VideoDetailCopyWithImpl(this._self, this._then);

  final _VideoDetail _self;
  final $Res Function(_VideoDetail) _then;

/// Create a copy of VideoDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? description = freezed,Object? cover = freezed,Object? score = freezed,Object? episodeCount = freezed,Object? isFinished = freezed,Object? tags = freezed,Object? hot = freezed,Object? like = freezed,Object? collect = freezed,Object? commentCount = freezed,Object? liked = freezed,Object? collected = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,Object? episodes = freezed,}) {
  return _then(_VideoDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,score: freezed == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as double?,episodeCount: freezed == episodeCount ? _self.episodeCount : episodeCount // ignore: cast_nullable_to_non_nullable
as int?,isFinished: freezed == isFinished ? _self.isFinished : isFinished // ignore: cast_nullable_to_non_nullable
as bool?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,like: freezed == like ? _self.like : like // ignore: cast_nullable_to_non_nullable
as int?,collect: freezed == collect ? _self.collect : collect // ignore: cast_nullable_to_non_nullable
as int?,commentCount: freezed == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,collected: freezed == collected ? _self.collected : collected // ignore: cast_nullable_to_non_nullable
as bool?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,episodes: freezed == episodes ? _self._episodes : episodes // ignore: cast_nullable_to_non_nullable
as List<EpisodeItem>?,
  ));
}


}


/// @nodoc
mixin _$PlaybackInfo {

 String get url;@JsonKey(name: 'expires_at') int? get expiresAt;@JsonKey(name: 'timestamp') int? get timestamp;@JsonKey(name: 'manifest_method') String? get manifestMethod; String? get hevc;@JsonKey(name: 'cdn') Map<String, dynamic>? get cdn;
/// Create a copy of PlaybackInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaybackInfoCopyWith<PlaybackInfo> get copyWith => _$PlaybackInfoCopyWithImpl<PlaybackInfo>(this as PlaybackInfo, _$identity);

  /// Serializes this PlaybackInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlaybackInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaybackInfo&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.timestamp, _this.timestamp) || other.timestamp == _this.timestamp)&&(identical(other.manifestMethod, _this.manifestMethod) || other.manifestMethod == _this.manifestMethod)&&(identical(other.hevc, _this.hevc) || other.hevc == _this.hevc)&&const DeepCollectionEquality().equals(other.cdn, _this.cdn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlaybackInfo;
  return Object.hash(runtimeType,_this.url,_this.expiresAt,_this.timestamp,_this.manifestMethod,_this.hevc,const DeepCollectionEquality().hash(_this.cdn));
}

@override
String toString() {
  final _this = this as PlaybackInfo;
  return 'PlaybackInfo(url: ${_this.url}, expiresAt: ${_this.expiresAt}, timestamp: ${_this.timestamp}, manifestMethod: ${_this.manifestMethod}, hevc: ${_this.hevc}, cdn: ${_this.cdn})';
}


}

/// @nodoc
abstract mixin class $PlaybackInfoCopyWith<$Res>  {
  factory $PlaybackInfoCopyWith(PlaybackInfo value, $Res Function(PlaybackInfo) _then) = _$PlaybackInfoCopyWithImpl;
@useResult
$Res call({
 String url,@JsonKey(name: 'expires_at') int? expiresAt,@JsonKey(name: 'timestamp') int? timestamp,@JsonKey(name: 'manifest_method') String? manifestMethod, String? hevc,@JsonKey(name: 'cdn') Map<String, dynamic>? cdn
});




}
/// @nodoc
class _$PlaybackInfoCopyWithImpl<$Res>
    implements $PlaybackInfoCopyWith<$Res> {
  _$PlaybackInfoCopyWithImpl(this._self, this._then);

  final PlaybackInfo _self;
  final $Res Function(PlaybackInfo) _then;

/// Create a copy of PlaybackInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? url = null,Object? expiresAt = freezed,Object? timestamp = freezed,Object? manifestMethod = freezed,Object? hevc = freezed,Object? cdn = freezed,}) {
  return _then(PlaybackInfo(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as int?,manifestMethod: freezed == manifestMethod ? _self.manifestMethod : manifestMethod // ignore: cast_nullable_to_non_nullable
as String?,hevc: freezed == hevc ? _self.hevc : hevc // ignore: cast_nullable_to_non_nullable
as String?,cdn: freezed == cdn ? _self.cdn : cdn // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlaybackInfo].
extension PlaybackInfoPatterns on PlaybackInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlaybackInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlaybackInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlaybackInfo value)  $default,){
final _that = this;
switch (_that) {
case _PlaybackInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlaybackInfo value)?  $default,){
final _that = this;
switch (_that) {
case _PlaybackInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String url, @JsonKey(name: 'expires_at')  int? expiresAt, @JsonKey(name: 'timestamp')  int? timestamp, @JsonKey(name: 'manifest_method')  String? manifestMethod,  String? hevc, @JsonKey(name: 'cdn')  Map<String, dynamic>? cdn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlaybackInfo() when $default != null:
return $default(_that.url,_that.expiresAt,_that.timestamp,_that.manifestMethod,_that.hevc,_that.cdn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String url, @JsonKey(name: 'expires_at')  int? expiresAt, @JsonKey(name: 'timestamp')  int? timestamp, @JsonKey(name: 'manifest_method')  String? manifestMethod,  String? hevc, @JsonKey(name: 'cdn')  Map<String, dynamic>? cdn)  $default,) {final _that = this;
switch (_that) {
case _PlaybackInfo():
return $default(_that.url,_that.expiresAt,_that.timestamp,_that.manifestMethod,_that.hevc,_that.cdn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String url, @JsonKey(name: 'expires_at')  int? expiresAt, @JsonKey(name: 'timestamp')  int? timestamp, @JsonKey(name: 'manifest_method')  String? manifestMethod,  String? hevc, @JsonKey(name: 'cdn')  Map<String, dynamic>? cdn)?  $default,) {final _that = this;
switch (_that) {
case _PlaybackInfo() when $default != null:
return $default(_that.url,_that.expiresAt,_that.timestamp,_that.manifestMethod,_that.hevc,_that.cdn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlaybackInfo implements PlaybackInfo {
  const _PlaybackInfo({required this.url, @JsonKey(name: 'expires_at') this.expiresAt, @JsonKey(name: 'timestamp') this.timestamp, @JsonKey(name: 'manifest_method') this.manifestMethod, this.hevc, @JsonKey(name: 'cdn')  Map<String, dynamic>? cdn}): _cdn = cdn;
  factory _PlaybackInfo.fromJson(Map<String, dynamic> json) => _$PlaybackInfoFromJson(json);

@override final  String url;
@override@JsonKey(name: 'expires_at') final  int? expiresAt;
@override@JsonKey(name: 'timestamp') final  int? timestamp;
@override@JsonKey(name: 'manifest_method') final  String? manifestMethod;
@override final  String? hevc;
 final  Map<String, dynamic>? _cdn;
@override@JsonKey(name: 'cdn') Map<String, dynamic>? get cdn {
  final value = _cdn;
  if (value == null) return null;
  if (_cdn is EqualUnmodifiableMapView) return _cdn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of PlaybackInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaybackInfoCopyWith<_PlaybackInfo> get copyWith => __$PlaybackInfoCopyWithImpl<_PlaybackInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlaybackInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlaybackInfo&&(identical(other.url, url) || other.url == url)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.timestamp, timestamp) || other.timestamp == timestamp)&&(identical(other.manifestMethod, manifestMethod) || other.manifestMethod == manifestMethod)&&(identical(other.hevc, hevc) || other.hevc == hevc)&&const DeepCollectionEquality().equals(other.cdn, _cdn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,url,expiresAt,timestamp,manifestMethod,hevc,const DeepCollectionEquality().hash(_cdn));
}

@override
String toString() {
    return 'PlaybackInfo(url: $url, expiresAt: $expiresAt, timestamp: $timestamp, manifestMethod: $manifestMethod, hevc: $hevc, cdn: $cdn)';
}


}

/// @nodoc
abstract mixin class _$PlaybackInfoCopyWith<$Res> implements $PlaybackInfoCopyWith<$Res> {
  factory _$PlaybackInfoCopyWith(_PlaybackInfo value, $Res Function(_PlaybackInfo) _then) = __$PlaybackInfoCopyWithImpl;
@override @useResult
$Res call({
 String url,@JsonKey(name: 'expires_at') int? expiresAt,@JsonKey(name: 'timestamp') int? timestamp,@JsonKey(name: 'manifest_method') String? manifestMethod, String? hevc,@JsonKey(name: 'cdn') Map<String, dynamic>? cdn
});




}
/// @nodoc
class __$PlaybackInfoCopyWithImpl<$Res>
    implements _$PlaybackInfoCopyWith<$Res> {
  __$PlaybackInfoCopyWithImpl(this._self, this._then);

  final _PlaybackInfo _self;
  final $Res Function(_PlaybackInfo) _then;

/// Create a copy of PlaybackInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? url = null,Object? expiresAt = freezed,Object? timestamp = freezed,Object? manifestMethod = freezed,Object? hevc = freezed,Object? cdn = freezed,}) {
  return _then(_PlaybackInfo(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int?,timestamp: freezed == timestamp ? _self.timestamp : timestamp // ignore: cast_nullable_to_non_nullable
as int?,manifestMethod: freezed == manifestMethod ? _self.manifestMethod : manifestMethod // ignore: cast_nullable_to_non_nullable
as String?,hevc: freezed == hevc ? _self.hevc : hevc // ignore: cast_nullable_to_non_nullable
as String?,cdn: freezed == cdn ? _self._cdn : cdn // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}


}

// dart format on

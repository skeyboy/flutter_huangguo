// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'extra.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TopicDetail {

 TopicItem get topic;@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? get videos;@JsonKey(name: 'page', defaultValue: 1) int? get page;@JsonKey(name: 'pages', defaultValue: 1) int? get pages;@JsonKey(name: 'total', defaultValue: 0) int? get total;@JsonKey(name: 'related', defaultValue: <TopicItem>[]) List<TopicItem>? get related;
/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TopicDetailCopyWith<TopicDetail> get copyWith => _$TopicDetailCopyWithImpl<TopicDetail>(this as TopicDetail, _$identity);

  /// Serializes this TopicDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TopicDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TopicDetail&&(identical(other.topic, _this.topic) || other.topic == _this.topic)&&const DeepCollectionEquality().equals(other.videos, _this.videos)&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.pages, _this.pages) || other.pages == _this.pages)&&(identical(other.total, _this.total) || other.total == _this.total)&&const DeepCollectionEquality().equals(other.related, _this.related));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TopicDetail;
  return Object.hash(runtimeType,_this.topic,const DeepCollectionEquality().hash(_this.videos),_this.page,_this.pages,_this.total,const DeepCollectionEquality().hash(_this.related));
}

@override
String toString() {
  final _this = this as TopicDetail;
  return 'TopicDetail(topic: ${_this.topic}, videos: ${_this.videos}, page: ${_this.page}, pages: ${_this.pages}, total: ${_this.total}, related: ${_this.related})';
}


}

/// @nodoc
abstract mixin class $TopicDetailCopyWith<$Res>  {
  factory $TopicDetailCopyWith(TopicDetail value, $Res Function(TopicDetail) _then) = _$TopicDetailCopyWithImpl;
@useResult
$Res call({
 TopicItem topic,@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? videos,@JsonKey(name: 'page', defaultValue: 1) int? page,@JsonKey(name: 'pages', defaultValue: 1) int? pages,@JsonKey(name: 'total', defaultValue: 0) int? total,@JsonKey(name: 'related', defaultValue: <TopicItem>[]) List<TopicItem>? related
});


$TopicItemCopyWith<$Res> get topic;

}
/// @nodoc
class _$TopicDetailCopyWithImpl<$Res>
    implements $TopicDetailCopyWith<$Res> {
  _$TopicDetailCopyWithImpl(this._self, this._then);

  final TopicDetail _self;
  final $Res Function(TopicDetail) _then;

/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? topic = null,Object? videos = freezed,Object? page = freezed,Object? pages = freezed,Object? total = freezed,Object? related = freezed,}) {
  return _then(TopicDetail(
topic: null == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as TopicItem,videos: freezed == videos ? _self.videos : videos // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,pages: freezed == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as int?,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,related: freezed == related ? _self.related : related // ignore: cast_nullable_to_non_nullable
as List<TopicItem>?,
  ));
}
/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TopicItemCopyWith<$Res> get topic {
  
  return $TopicItemCopyWith<$Res>(_self.topic, (value) {
    return _then(_self.copyWith(topic: value));
  });
}
}


/// Adds pattern-matching-related methods to [TopicDetail].
extension TopicDetailPatterns on TopicDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TopicDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TopicDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TopicDetail value)  $default,){
final _that = this;
switch (_that) {
case _TopicDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TopicDetail value)?  $default,){
final _that = this;
switch (_that) {
case _TopicDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TopicItem topic, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos, @JsonKey(name: 'page', defaultValue: 1)  int? page, @JsonKey(name: 'pages', defaultValue: 1)  int? pages, @JsonKey(name: 'total', defaultValue: 0)  int? total, @JsonKey(name: 'related', defaultValue: <TopicItem>[])  List<TopicItem>? related)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TopicDetail() when $default != null:
return $default(_that.topic,_that.videos,_that.page,_that.pages,_that.total,_that.related);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TopicItem topic, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos, @JsonKey(name: 'page', defaultValue: 1)  int? page, @JsonKey(name: 'pages', defaultValue: 1)  int? pages, @JsonKey(name: 'total', defaultValue: 0)  int? total, @JsonKey(name: 'related', defaultValue: <TopicItem>[])  List<TopicItem>? related)  $default,) {final _that = this;
switch (_that) {
case _TopicDetail():
return $default(_that.topic,_that.videos,_that.page,_that.pages,_that.total,_that.related);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TopicItem topic, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos, @JsonKey(name: 'page', defaultValue: 1)  int? page, @JsonKey(name: 'pages', defaultValue: 1)  int? pages, @JsonKey(name: 'total', defaultValue: 0)  int? total, @JsonKey(name: 'related', defaultValue: <TopicItem>[])  List<TopicItem>? related)?  $default,) {final _that = this;
switch (_that) {
case _TopicDetail() when $default != null:
return $default(_that.topic,_that.videos,_that.page,_that.pages,_that.total,_that.related);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TopicDetail implements TopicDetail {
  const _TopicDetail({required this.topic, @JsonKey(name: 'videos', defaultValue: <VideoCard>[])  List<VideoCard>? videos, @JsonKey(name: 'page', defaultValue: 1) this.page, @JsonKey(name: 'pages', defaultValue: 1) this.pages, @JsonKey(name: 'total', defaultValue: 0) this.total, @JsonKey(name: 'related', defaultValue: <TopicItem>[])  List<TopicItem>? related}): _videos = videos,_related = related;
  factory _TopicDetail.fromJson(Map<String, dynamic> json) => _$TopicDetailFromJson(json);

@override final  TopicItem topic;
 final  List<VideoCard>? _videos;
@override@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? get videos {
  final value = _videos;
  if (value == null) return null;
  if (_videos is EqualUnmodifiableListView) return _videos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: 'page', defaultValue: 1) final  int? page;
@override@JsonKey(name: 'pages', defaultValue: 1) final  int? pages;
@override@JsonKey(name: 'total', defaultValue: 0) final  int? total;
 final  List<TopicItem>? _related;
@override@JsonKey(name: 'related', defaultValue: <TopicItem>[]) List<TopicItem>? get related {
  final value = _related;
  if (value == null) return null;
  if (_related is EqualUnmodifiableListView) return _related;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TopicDetailCopyWith<_TopicDetail> get copyWith => __$TopicDetailCopyWithImpl<_TopicDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TopicDetailToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TopicDetail&&(identical(other.topic, topic) || other.topic == topic)&&const DeepCollectionEquality().equals(other.videos, _videos)&&(identical(other.page, page) || other.page == page)&&(identical(other.pages, pages) || other.pages == pages)&&(identical(other.total, total) || other.total == total)&&const DeepCollectionEquality().equals(other.related, _related));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,topic,const DeepCollectionEquality().hash(_videos),page,pages,total,const DeepCollectionEquality().hash(_related));
}

@override
String toString() {
    return 'TopicDetail(topic: $topic, videos: $videos, page: $page, pages: $pages, total: $total, related: $related)';
}


}

/// @nodoc
abstract mixin class _$TopicDetailCopyWith<$Res> implements $TopicDetailCopyWith<$Res> {
  factory _$TopicDetailCopyWith(_TopicDetail value, $Res Function(_TopicDetail) _then) = __$TopicDetailCopyWithImpl;
@override @useResult
$Res call({
 TopicItem topic,@JsonKey(name: 'videos', defaultValue: <VideoCard>[]) List<VideoCard>? videos,@JsonKey(name: 'page', defaultValue: 1) int? page,@JsonKey(name: 'pages', defaultValue: 1) int? pages,@JsonKey(name: 'total', defaultValue: 0) int? total,@JsonKey(name: 'related', defaultValue: <TopicItem>[]) List<TopicItem>? related
});


@override $TopicItemCopyWith<$Res> get topic;

}
/// @nodoc
class __$TopicDetailCopyWithImpl<$Res>
    implements _$TopicDetailCopyWith<$Res> {
  __$TopicDetailCopyWithImpl(this._self, this._then);

  final _TopicDetail _self;
  final $Res Function(_TopicDetail) _then;

/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? topic = null,Object? videos = freezed,Object? page = freezed,Object? pages = freezed,Object? total = freezed,Object? related = freezed,}) {
  return _then(_TopicDetail(
topic: null == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as TopicItem,videos: freezed == videos ? _self._videos : videos // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,page: freezed == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int?,pages: freezed == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as int?,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,related: freezed == related ? _self._related : related // ignore: cast_nullable_to_non_nullable
as List<TopicItem>?,
  ));
}

/// Create a copy of TopicDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TopicItemCopyWith<$Res> get topic {
  
  return $TopicItemCopyWith<$Res>(_self.topic, (value) {
    return _then(_self.copyWith(topic: value));
  });
}
}


/// @nodoc
mixin _$TopicItem {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get title;@JsonKey(fromJson: stringFromJson) String? get slug;@JsonKey(fromJson: stringFromJson) String? get cover;@JsonKey(fromJson: stringFromJson) String? get intro;@JsonKey(name: 'video_count') int? get videoCount;
/// Create a copy of TopicItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TopicItemCopyWith<TopicItem> get copyWith => _$TopicItemCopyWithImpl<TopicItem>(this as TopicItem, _$identity);

  /// Serializes this TopicItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TopicItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TopicItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.slug, _this.slug) || other.slug == _this.slug)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.intro, _this.intro) || other.intro == _this.intro)&&(identical(other.videoCount, _this.videoCount) || other.videoCount == _this.videoCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TopicItem;
  return Object.hash(runtimeType,_this.id,_this.title,_this.slug,_this.cover,_this.intro,_this.videoCount);
}

@override
String toString() {
  final _this = this as TopicItem;
  return 'TopicItem(id: ${_this.id}, title: ${_this.title}, slug: ${_this.slug}, cover: ${_this.cover}, intro: ${_this.intro}, videoCount: ${_this.videoCount})';
}


}

/// @nodoc
abstract mixin class $TopicItemCopyWith<$Res>  {
  factory $TopicItemCopyWith(TopicItem value, $Res Function(TopicItem) _then) = _$TopicItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? slug,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(fromJson: stringFromJson) String? intro,@JsonKey(name: 'video_count') int? videoCount
});




}
/// @nodoc
class _$TopicItemCopyWithImpl<$Res>
    implements $TopicItemCopyWith<$Res> {
  _$TopicItemCopyWithImpl(this._self, this._then);

  final TopicItem _self;
  final $Res Function(TopicItem) _then;

/// Create a copy of TopicItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? slug = freezed,Object? cover = freezed,Object? intro = freezed,Object? videoCount = freezed,}) {
  return _then(TopicItem(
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


/// Adds pattern-matching-related methods to [TopicItem].
extension TopicItemPatterns on TopicItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TopicItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TopicItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TopicItem value)  $default,){
final _that = this;
switch (_that) {
case _TopicItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TopicItem value)?  $default,){
final _that = this;
switch (_that) {
case _TopicItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? slug, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? intro, @JsonKey(name: 'video_count')  int? videoCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TopicItem() when $default != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? slug, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? intro, @JsonKey(name: 'video_count')  int? videoCount)  $default,) {final _that = this;
switch (_that) {
case _TopicItem():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? slug, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? intro, @JsonKey(name: 'video_count')  int? videoCount)?  $default,) {final _that = this;
switch (_that) {
case _TopicItem() when $default != null:
return $default(_that.id,_that.title,_that.slug,_that.cover,_that.intro,_that.videoCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TopicItem implements TopicItem {
  const _TopicItem({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.title, @JsonKey(fromJson: stringFromJson) this.slug, @JsonKey(fromJson: stringFromJson) this.cover, @JsonKey(fromJson: stringFromJson) this.intro, @JsonKey(name: 'video_count') this.videoCount});
  factory _TopicItem.fromJson(Map<String, dynamic> json) => _$TopicItemFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String title;
@override@JsonKey(fromJson: stringFromJson) final  String? slug;
@override@JsonKey(fromJson: stringFromJson) final  String? cover;
@override@JsonKey(fromJson: stringFromJson) final  String? intro;
@override@JsonKey(name: 'video_count') final  int? videoCount;

/// Create a copy of TopicItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TopicItemCopyWith<_TopicItem> get copyWith => __$TopicItemCopyWithImpl<_TopicItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TopicItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TopicItem&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.intro, intro) || other.intro == intro)&&(identical(other.videoCount, videoCount) || other.videoCount == videoCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,slug,cover,intro,videoCount);
}

@override
String toString() {
    return 'TopicItem(id: $id, title: $title, slug: $slug, cover: $cover, intro: $intro, videoCount: $videoCount)';
}


}

/// @nodoc
abstract mixin class _$TopicItemCopyWith<$Res> implements $TopicItemCopyWith<$Res> {
  factory _$TopicItemCopyWith(_TopicItem value, $Res Function(_TopicItem) _then) = __$TopicItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? slug,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(fromJson: stringFromJson) String? intro,@JsonKey(name: 'video_count') int? videoCount
});




}
/// @nodoc
class __$TopicItemCopyWithImpl<$Res>
    implements _$TopicItemCopyWith<$Res> {
  __$TopicItemCopyWithImpl(this._self, this._then);

  final _TopicItem _self;
  final $Res Function(_TopicItem) _then;

/// Create a copy of TopicItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? slug = freezed,Object? cover = freezed,Object? intro = freezed,Object? videoCount = freezed,}) {
  return _then(_TopicItem(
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
mixin _$PostCard {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get title;@JsonKey(fromJson: stringFromJson) String? get cover; int? get hot; List<String>? get tags;@JsonKey(name: 'created_at', fromJson: stringFromJson) String? get createdAt;
/// Create a copy of PostCard
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostCardCopyWith<PostCard> get copyWith => _$PostCardCopyWithImpl<PostCard>(this as PostCard, _$identity);

  /// Serializes this PostCard to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostCard;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostCard&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.hot, _this.hot) || other.hot == _this.hot)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostCard;
  return Object.hash(runtimeType,_this.id,_this.title,_this.cover,_this.hot,const DeepCollectionEquality().hash(_this.tags),_this.createdAt);
}

@override
String toString() {
  final _this = this as PostCard;
  return 'PostCard(id: ${_this.id}, title: ${_this.title}, cover: ${_this.cover}, hot: ${_this.hot}, tags: ${_this.tags}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $PostCardCopyWith<$Res>  {
  factory $PostCardCopyWith(PostCard value, $Res Function(PostCard) _then) = _$PostCardCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? cover, int? hot, List<String>? tags,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt
});




}
/// @nodoc
class _$PostCardCopyWithImpl<$Res>
    implements $PostCardCopyWith<$Res> {
  _$PostCardCopyWithImpl(this._self, this._then);

  final PostCard _self;
  final $Res Function(PostCard) _then;

/// Create a copy of PostCard
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? hot = freezed,Object? tags = freezed,Object? createdAt = freezed,}) {
  return _then(PostCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostCard].
extension PostCardPatterns on PostCard {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostCard value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostCard() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostCard value)  $default,){
final _that = this;
switch (_that) {
case _PostCard():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostCard value)?  $default,){
final _that = this;
switch (_that) {
case _PostCard() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover,  int? hot,  List<String>? tags, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostCard() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.hot,_that.tags,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover,  int? hot,  List<String>? tags, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)  $default,) {final _that = this;
switch (_that) {
case _PostCard():
return $default(_that.id,_that.title,_that.cover,_that.hot,_that.tags,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover,  int? hot,  List<String>? tags, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PostCard() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.hot,_that.tags,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostCard implements PostCard {
  const _PostCard({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.title, @JsonKey(fromJson: stringFromJson) this.cover, this.hot,  List<String>? tags, @JsonKey(name: 'created_at', fromJson: stringFromJson) this.createdAt}): _tags = tags;
  factory _PostCard.fromJson(Map<String, dynamic> json) => _$PostCardFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String title;
@override@JsonKey(fromJson: stringFromJson) final  String? cover;
@override final  int? hot;
 final  List<String>? _tags;
@override List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: 'created_at', fromJson: stringFromJson) final  String? createdAt;

/// Create a copy of PostCard
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostCardCopyWith<_PostCard> get copyWith => __$PostCardCopyWithImpl<_PostCard>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostCardToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostCard&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.hot, hot) || other.hot == hot)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,cover,hot,const DeepCollectionEquality().hash(_tags),createdAt);
}

@override
String toString() {
    return 'PostCard(id: $id, title: $title, cover: $cover, hot: $hot, tags: $tags, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$PostCardCopyWith<$Res> implements $PostCardCopyWith<$Res> {
  factory _$PostCardCopyWith(_PostCard value, $Res Function(_PostCard) _then) = __$PostCardCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? cover, int? hot, List<String>? tags,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt
});




}
/// @nodoc
class __$PostCardCopyWithImpl<$Res>
    implements _$PostCardCopyWith<$Res> {
  __$PostCardCopyWithImpl(this._self, this._then);

  final _PostCard _self;
  final $Res Function(_PostCard) _then;

/// Create a copy of PostCard
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? hot = freezed,Object? tags = freezed,Object? createdAt = freezed,}) {
  return _then(_PostCard(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PostDetail {

@JsonKey(name: 'id', fromJson: requiredStringFromJson) String get id; String get title;@JsonKey(fromJson: stringFromJson) String? get cover;@JsonKey(fromJson: stringFromJson) String? get content; int? get hot; int? get like; int? get collect; List<String>? get tags;@JsonKey(name: 'author_id') int? get authorId;@JsonKey(name: 'author_name', fromJson: stringFromJson) String? get authorName;@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? get authorAvatar; bool? get liked; bool? get collected;@JsonKey(name: 'author_following') bool? get authorFollowing;
/// Create a copy of PostDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostDetailCopyWith<PostDetail> get copyWith => _$PostDetailCopyWithImpl<PostDetail>(this as PostDetail, _$identity);

  /// Serializes this PostDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PostDetail;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostDetail&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.content, _this.content) || other.content == _this.content)&&(identical(other.hot, _this.hot) || other.hot == _this.hot)&&(identical(other.like, _this.like) || other.like == _this.like)&&(identical(other.collect, _this.collect) || other.collect == _this.collect)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.authorId, _this.authorId) || other.authorId == _this.authorId)&&(identical(other.authorName, _this.authorName) || other.authorName == _this.authorName)&&(identical(other.authorAvatar, _this.authorAvatar) || other.authorAvatar == _this.authorAvatar)&&(identical(other.liked, _this.liked) || other.liked == _this.liked)&&(identical(other.collected, _this.collected) || other.collected == _this.collected)&&(identical(other.authorFollowing, _this.authorFollowing) || other.authorFollowing == _this.authorFollowing));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PostDetail;
  return Object.hash(runtimeType,_this.id,_this.title,_this.cover,_this.content,_this.hot,_this.like,_this.collect,const DeepCollectionEquality().hash(_this.tags),_this.authorId,_this.authorName,_this.authorAvatar,_this.liked,_this.collected,_this.authorFollowing);
}

@override
String toString() {
  final _this = this as PostDetail;
  return 'PostDetail(id: ${_this.id}, title: ${_this.title}, cover: ${_this.cover}, content: ${_this.content}, hot: ${_this.hot}, like: ${_this.like}, collect: ${_this.collect}, tags: ${_this.tags}, authorId: ${_this.authorId}, authorName: ${_this.authorName}, authorAvatar: ${_this.authorAvatar}, liked: ${_this.liked}, collected: ${_this.collected}, authorFollowing: ${_this.authorFollowing})';
}


}

/// @nodoc
abstract mixin class $PostDetailCopyWith<$Res>  {
  factory $PostDetailCopyWith(PostDetail value, $Res Function(PostDetail) _then) = _$PostDetailCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(fromJson: stringFromJson) String? content, int? hot, int? like, int? collect, List<String>? tags,@JsonKey(name: 'author_id') int? authorId,@JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar, bool? liked, bool? collected,@JsonKey(name: 'author_following') bool? authorFollowing
});




}
/// @nodoc
class _$PostDetailCopyWithImpl<$Res>
    implements $PostDetailCopyWith<$Res> {
  _$PostDetailCopyWithImpl(this._self, this._then);

  final PostDetail _self;
  final $Res Function(PostDetail) _then;

/// Create a copy of PostDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? content = freezed,Object? hot = freezed,Object? like = freezed,Object? collect = freezed,Object? tags = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,Object? liked = freezed,Object? collected = freezed,Object? authorFollowing = freezed,}) {
  return _then(PostDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,like: freezed == like ? _self.like : like // ignore: cast_nullable_to_non_nullable
as int?,collect: freezed == collect ? _self.collect : collect // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,collected: freezed == collected ? _self.collected : collected // ignore: cast_nullable_to_non_nullable
as bool?,authorFollowing: freezed == authorFollowing ? _self.authorFollowing : authorFollowing // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostDetail].
extension PostDetailPatterns on PostDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostDetail value)  $default,){
final _that = this;
switch (_that) {
case _PostDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostDetail value)?  $default,){
final _that = this;
switch (_that) {
case _PostDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? content,  int? hot,  int? like,  int? collect,  List<String>? tags, @JsonKey(name: 'author_id')  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar,  bool? liked,  bool? collected, @JsonKey(name: 'author_following')  bool? authorFollowing)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostDetail() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.content,_that.hot,_that.like,_that.collect,_that.tags,_that.authorId,_that.authorName,_that.authorAvatar,_that.liked,_that.collected,_that.authorFollowing);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? content,  int? hot,  int? like,  int? collect,  List<String>? tags, @JsonKey(name: 'author_id')  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar,  bool? liked,  bool? collected, @JsonKey(name: 'author_following')  bool? authorFollowing)  $default,) {final _that = this;
switch (_that) {
case _PostDetail():
return $default(_that.id,_that.title,_that.cover,_that.content,_that.hot,_that.like,_that.collect,_that.tags,_that.authorId,_that.authorName,_that.authorAvatar,_that.liked,_that.collected,_that.authorFollowing);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: requiredStringFromJson)  String id,  String title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(fromJson: stringFromJson)  String? content,  int? hot,  int? like,  int? collect,  List<String>? tags, @JsonKey(name: 'author_id')  int? authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson)  String? authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson)  String? authorAvatar,  bool? liked,  bool? collected, @JsonKey(name: 'author_following')  bool? authorFollowing)?  $default,) {final _that = this;
switch (_that) {
case _PostDetail() when $default != null:
return $default(_that.id,_that.title,_that.cover,_that.content,_that.hot,_that.like,_that.collect,_that.tags,_that.authorId,_that.authorName,_that.authorAvatar,_that.liked,_that.collected,_that.authorFollowing);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostDetail implements PostDetail {
  const _PostDetail({@JsonKey(name: 'id', fromJson: requiredStringFromJson) required this.id, required this.title, @JsonKey(fromJson: stringFromJson) this.cover, @JsonKey(fromJson: stringFromJson) this.content, this.hot, this.like, this.collect,  List<String>? tags, @JsonKey(name: 'author_id') this.authorId, @JsonKey(name: 'author_name', fromJson: stringFromJson) this.authorName, @JsonKey(name: 'author_avatar', fromJson: stringFromJson) this.authorAvatar, this.liked, this.collected, @JsonKey(name: 'author_following') this.authorFollowing}): _tags = tags;
  factory _PostDetail.fromJson(Map<String, dynamic> json) => _$PostDetailFromJson(json);

@override@JsonKey(name: 'id', fromJson: requiredStringFromJson) final  String id;
@override final  String title;
@override@JsonKey(fromJson: stringFromJson) final  String? cover;
@override@JsonKey(fromJson: stringFromJson) final  String? content;
@override final  int? hot;
@override final  int? like;
@override final  int? collect;
 final  List<String>? _tags;
@override List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(name: 'author_id') final  int? authorId;
@override@JsonKey(name: 'author_name', fromJson: stringFromJson) final  String? authorName;
@override@JsonKey(name: 'author_avatar', fromJson: stringFromJson) final  String? authorAvatar;
@override final  bool? liked;
@override final  bool? collected;
@override@JsonKey(name: 'author_following') final  bool? authorFollowing;

/// Create a copy of PostDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostDetailCopyWith<_PostDetail> get copyWith => __$PostDetailCopyWithImpl<_PostDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostDetailToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostDetail&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.content, content) || other.content == content)&&(identical(other.hot, hot) || other.hot == hot)&&(identical(other.like, like) || other.like == like)&&(identical(other.collect, collect) || other.collect == collect)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.authorName, authorName) || other.authorName == authorName)&&(identical(other.authorAvatar, authorAvatar) || other.authorAvatar == authorAvatar)&&(identical(other.liked, liked) || other.liked == liked)&&(identical(other.collected, collected) || other.collected == collected)&&(identical(other.authorFollowing, authorFollowing) || other.authorFollowing == authorFollowing));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,cover,content,hot,like,collect,const DeepCollectionEquality().hash(_tags),authorId,authorName,authorAvatar,liked,collected,authorFollowing);
}

@override
String toString() {
    return 'PostDetail(id: $id, title: $title, cover: $cover, content: $content, hot: $hot, like: $like, collect: $collect, tags: $tags, authorId: $authorId, authorName: $authorName, authorAvatar: $authorAvatar, liked: $liked, collected: $collected, authorFollowing: $authorFollowing)';
}


}

/// @nodoc
abstract mixin class _$PostDetailCopyWith<$Res> implements $PostDetailCopyWith<$Res> {
  factory _$PostDetailCopyWith(_PostDetail value, $Res Function(_PostDetail) _then) = __$PostDetailCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: requiredStringFromJson) String id, String title,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(fromJson: stringFromJson) String? content, int? hot, int? like, int? collect, List<String>? tags,@JsonKey(name: 'author_id') int? authorId,@JsonKey(name: 'author_name', fromJson: stringFromJson) String? authorName,@JsonKey(name: 'author_avatar', fromJson: stringFromJson) String? authorAvatar, bool? liked, bool? collected,@JsonKey(name: 'author_following') bool? authorFollowing
});




}
/// @nodoc
class __$PostDetailCopyWithImpl<$Res>
    implements _$PostDetailCopyWith<$Res> {
  __$PostDetailCopyWithImpl(this._self, this._then);

  final _PostDetail _self;
  final $Res Function(_PostDetail) _then;

/// Create a copy of PostDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? cover = freezed,Object? content = freezed,Object? hot = freezed,Object? like = freezed,Object? collect = freezed,Object? tags = freezed,Object? authorId = freezed,Object? authorName = freezed,Object? authorAvatar = freezed,Object? liked = freezed,Object? collected = freezed,Object? authorFollowing = freezed,}) {
  return _then(_PostDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,hot: freezed == hot ? _self.hot : hot // ignore: cast_nullable_to_non_nullable
as int?,like: freezed == like ? _self.like : like // ignore: cast_nullable_to_non_nullable
as int?,collect: freezed == collect ? _self.collect : collect // ignore: cast_nullable_to_non_nullable
as int?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as int?,authorName: freezed == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String?,authorAvatar: freezed == authorAvatar ? _self.authorAvatar : authorAvatar // ignore: cast_nullable_to_non_nullable
as String?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,collected: freezed == collected ? _self.collected : collected // ignore: cast_nullable_to_non_nullable
as bool?,authorFollowing: freezed == authorFollowing ? _self.authorFollowing : authorFollowing // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$AuthorProfile {

@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int get id;@JsonKey(fromJson: stringFromJson) String? get username;@JsonKey(fromJson: stringFromJson) String? get nickname;@JsonKey(fromJson: stringFromJson) String? get avatar;@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? get avatarColor;@JsonKey(fromJson: stringFromJson) String? get sign;@JsonKey(fromJson: stringFromJson) String? get desc; int? get followers;@JsonKey(name: 'followers_count') int? get followersCount;@JsonKey(name: 'fans') int? get fans; int? get following;@JsonKey(name: 'following_count') int? get followingCount;@JsonKey(name: 'like_count') int? get likeCount;@JsonKey(name: 'collect_count') int? get collectCount;@JsonKey(name: 'view_count') int? get viewCount;@JsonKey(name: 'video_count') int? get videoCount;@JsonKey(name: 'post_count') int? get postCount;@JsonKey(name: 'is_following', fromJson: boolFromJson) bool? get isFollowing;@JsonKey(name: 'created_at', fromJson: stringFromJson) String? get createdAt;
/// Create a copy of AuthorProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthorProfileCopyWith<AuthorProfile> get copyWith => _$AuthorProfileCopyWithImpl<AuthorProfile>(this as AuthorProfile, _$identity);

  /// Serializes this AuthorProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AuthorProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthorProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.nickname, _this.nickname) || other.nickname == _this.nickname)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.avatarColor, _this.avatarColor) || other.avatarColor == _this.avatarColor)&&(identical(other.sign, _this.sign) || other.sign == _this.sign)&&(identical(other.desc, _this.desc) || other.desc == _this.desc)&&(identical(other.followers, _this.followers) || other.followers == _this.followers)&&(identical(other.followersCount, _this.followersCount) || other.followersCount == _this.followersCount)&&(identical(other.fans, _this.fans) || other.fans == _this.fans)&&(identical(other.following, _this.following) || other.following == _this.following)&&(identical(other.followingCount, _this.followingCount) || other.followingCount == _this.followingCount)&&(identical(other.likeCount, _this.likeCount) || other.likeCount == _this.likeCount)&&(identical(other.collectCount, _this.collectCount) || other.collectCount == _this.collectCount)&&(identical(other.viewCount, _this.viewCount) || other.viewCount == _this.viewCount)&&(identical(other.videoCount, _this.videoCount) || other.videoCount == _this.videoCount)&&(identical(other.postCount, _this.postCount) || other.postCount == _this.postCount)&&(identical(other.isFollowing, _this.isFollowing) || other.isFollowing == _this.isFollowing)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AuthorProfile;
  return Object.hashAll([runtimeType,_this.id,_this.username,_this.nickname,_this.avatar,_this.avatarColor,_this.sign,_this.desc,_this.followers,_this.followersCount,_this.fans,_this.following,_this.followingCount,_this.likeCount,_this.collectCount,_this.viewCount,_this.videoCount,_this.postCount,_this.isFollowing,_this.createdAt]);
}

@override
String toString() {
  final _this = this as AuthorProfile;
  return 'AuthorProfile(id: ${_this.id}, username: ${_this.username}, nickname: ${_this.nickname}, avatar: ${_this.avatar}, avatarColor: ${_this.avatarColor}, sign: ${_this.sign}, desc: ${_this.desc}, followers: ${_this.followers}, followersCount: ${_this.followersCount}, fans: ${_this.fans}, following: ${_this.following}, followingCount: ${_this.followingCount}, likeCount: ${_this.likeCount}, collectCount: ${_this.collectCount}, viewCount: ${_this.viewCount}, videoCount: ${_this.videoCount}, postCount: ${_this.postCount}, isFollowing: ${_this.isFollowing}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $AuthorProfileCopyWith<$Res>  {
  factory $AuthorProfileCopyWith(AuthorProfile value, $Res Function(AuthorProfile) _then) = _$AuthorProfileCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(fromJson: stringFromJson) String? username,@JsonKey(fromJson: stringFromJson) String? nickname,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(fromJson: stringFromJson) String? sign,@JsonKey(fromJson: stringFromJson) String? desc, int? followers,@JsonKey(name: 'followers_count') int? followersCount,@JsonKey(name: 'fans') int? fans, int? following,@JsonKey(name: 'following_count') int? followingCount,@JsonKey(name: 'like_count') int? likeCount,@JsonKey(name: 'collect_count') int? collectCount,@JsonKey(name: 'view_count') int? viewCount,@JsonKey(name: 'video_count') int? videoCount,@JsonKey(name: 'post_count') int? postCount,@JsonKey(name: 'is_following', fromJson: boolFromJson) bool? isFollowing,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt
});




}
/// @nodoc
class _$AuthorProfileCopyWithImpl<$Res>
    implements $AuthorProfileCopyWith<$Res> {
  _$AuthorProfileCopyWithImpl(this._self, this._then);

  final AuthorProfile _self;
  final $Res Function(AuthorProfile) _then;

/// Create a copy of AuthorProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? username = freezed,Object? nickname = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? sign = freezed,Object? desc = freezed,Object? followers = freezed,Object? followersCount = freezed,Object? fans = freezed,Object? following = freezed,Object? followingCount = freezed,Object? likeCount = freezed,Object? collectCount = freezed,Object? viewCount = freezed,Object? videoCount = freezed,Object? postCount = freezed,Object? isFollowing = freezed,Object? createdAt = freezed,}) {
  return _then(AuthorProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,sign: freezed == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,followersCount: freezed == followersCount ? _self.followersCount : followersCount // ignore: cast_nullable_to_non_nullable
as int?,fans: freezed == fans ? _self.fans : fans // ignore: cast_nullable_to_non_nullable
as int?,following: freezed == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int?,followingCount: freezed == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int?,likeCount: freezed == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int?,collectCount: freezed == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int?,viewCount: freezed == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int?,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,postCount: freezed == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int?,isFollowing: freezed == isFollowing ? _self.isFollowing : isFollowing // ignore: cast_nullable_to_non_nullable
as bool?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AuthorProfile].
extension AuthorProfilePatterns on AuthorProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AuthorProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AuthorProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AuthorProfile value)  $default,){
final _that = this;
switch (_that) {
case _AuthorProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AuthorProfile value)?  $default,){
final _that = this;
switch (_that) {
case _AuthorProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? username, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign, @JsonKey(fromJson: stringFromJson)  String? desc,  int? followers, @JsonKey(name: 'followers_count')  int? followersCount, @JsonKey(name: 'fans')  int? fans,  int? following, @JsonKey(name: 'following_count')  int? followingCount, @JsonKey(name: 'like_count')  int? likeCount, @JsonKey(name: 'collect_count')  int? collectCount, @JsonKey(name: 'view_count')  int? viewCount, @JsonKey(name: 'video_count')  int? videoCount, @JsonKey(name: 'post_count')  int? postCount, @JsonKey(name: 'is_following', fromJson: boolFromJson)  bool? isFollowing, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AuthorProfile() when $default != null:
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.followers,_that.followersCount,_that.fans,_that.following,_that.followingCount,_that.likeCount,_that.collectCount,_that.viewCount,_that.videoCount,_that.postCount,_that.isFollowing,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? username, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign, @JsonKey(fromJson: stringFromJson)  String? desc,  int? followers, @JsonKey(name: 'followers_count')  int? followersCount, @JsonKey(name: 'fans')  int? fans,  int? following, @JsonKey(name: 'following_count')  int? followingCount, @JsonKey(name: 'like_count')  int? likeCount, @JsonKey(name: 'collect_count')  int? collectCount, @JsonKey(name: 'view_count')  int? viewCount, @JsonKey(name: 'video_count')  int? videoCount, @JsonKey(name: 'post_count')  int? postCount, @JsonKey(name: 'is_following', fromJson: boolFromJson)  bool? isFollowing, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)  $default,) {final _that = this;
switch (_that) {
case _AuthorProfile():
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.followers,_that.followersCount,_that.fans,_that.following,_that.followingCount,_that.likeCount,_that.collectCount,_that.viewCount,_that.videoCount,_that.postCount,_that.isFollowing,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? username, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign, @JsonKey(fromJson: stringFromJson)  String? desc,  int? followers, @JsonKey(name: 'followers_count')  int? followersCount, @JsonKey(name: 'fans')  int? fans,  int? following, @JsonKey(name: 'following_count')  int? followingCount, @JsonKey(name: 'like_count')  int? likeCount, @JsonKey(name: 'collect_count')  int? collectCount, @JsonKey(name: 'view_count')  int? viewCount, @JsonKey(name: 'video_count')  int? videoCount, @JsonKey(name: 'post_count')  int? postCount, @JsonKey(name: 'is_following', fromJson: boolFromJson)  bool? isFollowing, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _AuthorProfile() when $default != null:
return $default(_that.id,_that.username,_that.nickname,_that.avatar,_that.avatarColor,_that.sign,_that.desc,_that.followers,_that.followersCount,_that.fans,_that.following,_that.followingCount,_that.likeCount,_that.collectCount,_that.viewCount,_that.videoCount,_that.postCount,_that.isFollowing,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AuthorProfile extends AuthorProfile {
  const _AuthorProfile({@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) required this.id, @JsonKey(fromJson: stringFromJson) this.username, @JsonKey(fromJson: stringFromJson) this.nickname, @JsonKey(fromJson: stringFromJson) this.avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson) this.avatarColor, @JsonKey(fromJson: stringFromJson) this.sign, @JsonKey(fromJson: stringFromJson) this.desc, this.followers, @JsonKey(name: 'followers_count') this.followersCount, @JsonKey(name: 'fans') this.fans, this.following, @JsonKey(name: 'following_count') this.followingCount, @JsonKey(name: 'like_count') this.likeCount, @JsonKey(name: 'collect_count') this.collectCount, @JsonKey(name: 'view_count') this.viewCount, @JsonKey(name: 'video_count') this.videoCount, @JsonKey(name: 'post_count') this.postCount, @JsonKey(name: 'is_following', fromJson: boolFromJson) this.isFollowing, @JsonKey(name: 'created_at', fromJson: stringFromJson) this.createdAt}): super._();
  factory _AuthorProfile.fromJson(Map<String, dynamic> json) => _$AuthorProfileFromJson(json);

@override@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) final  int id;
@override@JsonKey(fromJson: stringFromJson) final  String? username;
@override@JsonKey(fromJson: stringFromJson) final  String? nickname;
@override@JsonKey(fromJson: stringFromJson) final  String? avatar;
@override@JsonKey(name: 'avatar_color', fromJson: stringFromJson) final  String? avatarColor;
@override@JsonKey(fromJson: stringFromJson) final  String? sign;
@override@JsonKey(fromJson: stringFromJson) final  String? desc;
@override final  int? followers;
@override@JsonKey(name: 'followers_count') final  int? followersCount;
@override@JsonKey(name: 'fans') final  int? fans;
@override final  int? following;
@override@JsonKey(name: 'following_count') final  int? followingCount;
@override@JsonKey(name: 'like_count') final  int? likeCount;
@override@JsonKey(name: 'collect_count') final  int? collectCount;
@override@JsonKey(name: 'view_count') final  int? viewCount;
@override@JsonKey(name: 'video_count') final  int? videoCount;
@override@JsonKey(name: 'post_count') final  int? postCount;
@override@JsonKey(name: 'is_following', fromJson: boolFromJson) final  bool? isFollowing;
@override@JsonKey(name: 'created_at', fromJson: stringFromJson) final  String? createdAt;

/// Create a copy of AuthorProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AuthorProfileCopyWith<_AuthorProfile> get copyWith => __$AuthorProfileCopyWithImpl<_AuthorProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AuthorProfileToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AuthorProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.username, username) || other.username == username)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.avatarColor, avatarColor) || other.avatarColor == avatarColor)&&(identical(other.sign, sign) || other.sign == sign)&&(identical(other.desc, desc) || other.desc == desc)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.followersCount, followersCount) || other.followersCount == followersCount)&&(identical(other.fans, fans) || other.fans == fans)&&(identical(other.following, following) || other.following == following)&&(identical(other.followingCount, followingCount) || other.followingCount == followingCount)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&(identical(other.collectCount, collectCount) || other.collectCount == collectCount)&&(identical(other.viewCount, viewCount) || other.viewCount == viewCount)&&(identical(other.videoCount, videoCount) || other.videoCount == videoCount)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.isFollowing, isFollowing) || other.isFollowing == isFollowing)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,username,nickname,avatar,avatarColor,sign,desc,followers,followersCount,fans,following,followingCount,likeCount,collectCount,viewCount,videoCount,postCount,isFollowing,createdAt]);
}

@override
String toString() {
    return 'AuthorProfile(id: $id, username: $username, nickname: $nickname, avatar: $avatar, avatarColor: $avatarColor, sign: $sign, desc: $desc, followers: $followers, followersCount: $followersCount, fans: $fans, following: $following, followingCount: $followingCount, likeCount: $likeCount, collectCount: $collectCount, viewCount: $viewCount, videoCount: $videoCount, postCount: $postCount, isFollowing: $isFollowing, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$AuthorProfileCopyWith<$Res> implements $AuthorProfileCopyWith<$Res> {
  factory _$AuthorProfileCopyWith(_AuthorProfile value, $Res Function(_AuthorProfile) _then) = __$AuthorProfileCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(fromJson: stringFromJson) String? username,@JsonKey(fromJson: stringFromJson) String? nickname,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(fromJson: stringFromJson) String? sign,@JsonKey(fromJson: stringFromJson) String? desc, int? followers,@JsonKey(name: 'followers_count') int? followersCount,@JsonKey(name: 'fans') int? fans, int? following,@JsonKey(name: 'following_count') int? followingCount,@JsonKey(name: 'like_count') int? likeCount,@JsonKey(name: 'collect_count') int? collectCount,@JsonKey(name: 'view_count') int? viewCount,@JsonKey(name: 'video_count') int? videoCount,@JsonKey(name: 'post_count') int? postCount,@JsonKey(name: 'is_following', fromJson: boolFromJson) bool? isFollowing,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt
});




}
/// @nodoc
class __$AuthorProfileCopyWithImpl<$Res>
    implements _$AuthorProfileCopyWith<$Res> {
  __$AuthorProfileCopyWithImpl(this._self, this._then);

  final _AuthorProfile _self;
  final $Res Function(_AuthorProfile) _then;

/// Create a copy of AuthorProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? username = freezed,Object? nickname = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? sign = freezed,Object? desc = freezed,Object? followers = freezed,Object? followersCount = freezed,Object? fans = freezed,Object? following = freezed,Object? followingCount = freezed,Object? likeCount = freezed,Object? collectCount = freezed,Object? viewCount = freezed,Object? videoCount = freezed,Object? postCount = freezed,Object? isFollowing = freezed,Object? createdAt = freezed,}) {
  return _then(_AuthorProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,sign: freezed == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String?,desc: freezed == desc ? _self.desc : desc // ignore: cast_nullable_to_non_nullable
as String?,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,followersCount: freezed == followersCount ? _self.followersCount : followersCount // ignore: cast_nullable_to_non_nullable
as int?,fans: freezed == fans ? _self.fans : fans // ignore: cast_nullable_to_non_nullable
as int?,following: freezed == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int?,followingCount: freezed == followingCount ? _self.followingCount : followingCount // ignore: cast_nullable_to_non_nullable
as int?,likeCount: freezed == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int?,collectCount: freezed == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int?,viewCount: freezed == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int?,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,postCount: freezed == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int?,isFollowing: freezed == isFollowing ? _self.isFollowing : isFollowing // ignore: cast_nullable_to_non_nullable
as bool?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$AuthorStats {

@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0) int get userId;@JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0) int? get videoCount;@JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0) int? get postCount;@JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0) int? get followers;@JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0) int? get following;@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int? get likeCount;@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int? get collectCount;@JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0) int? get viewCount;@JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0) int? get commentCount;@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int? get historyCount;
/// Create a copy of AuthorStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthorStatsCopyWith<AuthorStats> get copyWith => _$AuthorStatsCopyWithImpl<AuthorStats>(this as AuthorStats, _$identity);

  /// Serializes this AuthorStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AuthorStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthorStats&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.videoCount, _this.videoCount) || other.videoCount == _this.videoCount)&&(identical(other.postCount, _this.postCount) || other.postCount == _this.postCount)&&(identical(other.followers, _this.followers) || other.followers == _this.followers)&&(identical(other.following, _this.following) || other.following == _this.following)&&(identical(other.likeCount, _this.likeCount) || other.likeCount == _this.likeCount)&&(identical(other.collectCount, _this.collectCount) || other.collectCount == _this.collectCount)&&(identical(other.viewCount, _this.viewCount) || other.viewCount == _this.viewCount)&&(identical(other.commentCount, _this.commentCount) || other.commentCount == _this.commentCount)&&(identical(other.historyCount, _this.historyCount) || other.historyCount == _this.historyCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AuthorStats;
  return Object.hash(runtimeType,_this.userId,_this.videoCount,_this.postCount,_this.followers,_this.following,_this.likeCount,_this.collectCount,_this.viewCount,_this.commentCount,_this.historyCount);
}

@override
String toString() {
  final _this = this as AuthorStats;
  return 'AuthorStats(userId: ${_this.userId}, videoCount: ${_this.videoCount}, postCount: ${_this.postCount}, followers: ${_this.followers}, following: ${_this.following}, likeCount: ${_this.likeCount}, collectCount: ${_this.collectCount}, viewCount: ${_this.viewCount}, commentCount: ${_this.commentCount}, historyCount: ${_this.historyCount})';
}


}

/// @nodoc
abstract mixin class $AuthorStatsCopyWith<$Res>  {
  factory $AuthorStatsCopyWith(AuthorStats value, $Res Function(AuthorStats) _then) = _$AuthorStatsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0) int userId,@JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0) int? videoCount,@JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0) int? postCount,@JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0) int? followers,@JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0) int? following,@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int? likeCount,@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int? collectCount,@JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0) int? viewCount,@JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0) int? commentCount,@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int? historyCount
});




}
/// @nodoc
class _$AuthorStatsCopyWithImpl<$Res>
    implements $AuthorStatsCopyWith<$Res> {
  _$AuthorStatsCopyWithImpl(this._self, this._then);

  final AuthorStats _self;
  final $Res Function(AuthorStats) _then;

/// Create a copy of AuthorStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = null,Object? videoCount = freezed,Object? postCount = freezed,Object? followers = freezed,Object? following = freezed,Object? likeCount = freezed,Object? collectCount = freezed,Object? viewCount = freezed,Object? commentCount = freezed,Object? historyCount = freezed,}) {
  return _then(AuthorStats(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,postCount: freezed == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int?,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,following: freezed == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int?,likeCount: freezed == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int?,collectCount: freezed == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int?,viewCount: freezed == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int?,commentCount: freezed == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int?,historyCount: freezed == historyCount ? _self.historyCount : historyCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AuthorStats].
extension AuthorStatsPatterns on AuthorStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AuthorStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AuthorStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AuthorStats value)  $default,){
final _that = this;
switch (_that) {
case _AuthorStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AuthorStats value)?  $default,){
final _that = this;
switch (_that) {
case _AuthorStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0)  int userId, @JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0)  int? videoCount, @JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0)  int? postCount, @JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0)  int? followers, @JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0)  int? following, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int? likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int? collectCount, @JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0)  int? viewCount, @JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0)  int? commentCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int? historyCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AuthorStats() when $default != null:
return $default(_that.userId,_that.videoCount,_that.postCount,_that.followers,_that.following,_that.likeCount,_that.collectCount,_that.viewCount,_that.commentCount,_that.historyCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0)  int userId, @JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0)  int? videoCount, @JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0)  int? postCount, @JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0)  int? followers, @JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0)  int? following, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int? likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int? collectCount, @JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0)  int? viewCount, @JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0)  int? commentCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int? historyCount)  $default,) {final _that = this;
switch (_that) {
case _AuthorStats():
return $default(_that.userId,_that.videoCount,_that.postCount,_that.followers,_that.following,_that.likeCount,_that.collectCount,_that.viewCount,_that.commentCount,_that.historyCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0)  int userId, @JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0)  int? videoCount, @JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0)  int? postCount, @JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0)  int? followers, @JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0)  int? following, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0)  int? likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0)  int? collectCount, @JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0)  int? viewCount, @JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0)  int? commentCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0)  int? historyCount)?  $default,) {final _that = this;
switch (_that) {
case _AuthorStats() when $default != null:
return $default(_that.userId,_that.videoCount,_that.postCount,_that.followers,_that.following,_that.likeCount,_that.collectCount,_that.viewCount,_that.commentCount,_that.historyCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AuthorStats implements AuthorStats {
  const _AuthorStats({@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0) required this.userId, @JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0) this.videoCount, @JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0) this.postCount, @JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0) this.followers, @JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0) this.following, @JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) this.likeCount, @JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) this.collectCount, @JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0) this.viewCount, @JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0) this.commentCount, @JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) this.historyCount});
  factory _AuthorStats.fromJson(Map<String, dynamic> json) => _$AuthorStatsFromJson(json);

@override@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0) final  int userId;
@override@JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0) final  int? videoCount;
@override@JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0) final  int? postCount;
@override@JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0) final  int? followers;
@override@JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0) final  int? following;
@override@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) final  int? likeCount;
@override@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) final  int? collectCount;
@override@JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0) final  int? viewCount;
@override@JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0) final  int? commentCount;
@override@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) final  int? historyCount;

/// Create a copy of AuthorStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AuthorStatsCopyWith<_AuthorStats> get copyWith => __$AuthorStatsCopyWithImpl<_AuthorStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AuthorStatsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AuthorStats&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.videoCount, videoCount) || other.videoCount == videoCount)&&(identical(other.postCount, postCount) || other.postCount == postCount)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.following, following) || other.following == following)&&(identical(other.likeCount, likeCount) || other.likeCount == likeCount)&&(identical(other.collectCount, collectCount) || other.collectCount == collectCount)&&(identical(other.viewCount, viewCount) || other.viewCount == viewCount)&&(identical(other.commentCount, commentCount) || other.commentCount == commentCount)&&(identical(other.historyCount, historyCount) || other.historyCount == historyCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,userId,videoCount,postCount,followers,following,likeCount,collectCount,viewCount,commentCount,historyCount);
}

@override
String toString() {
    return 'AuthorStats(userId: $userId, videoCount: $videoCount, postCount: $postCount, followers: $followers, following: $following, likeCount: $likeCount, collectCount: $collectCount, viewCount: $viewCount, commentCount: $commentCount, historyCount: $historyCount)';
}


}

/// @nodoc
abstract mixin class _$AuthorStatsCopyWith<$Res> implements $AuthorStatsCopyWith<$Res> {
  factory _$AuthorStatsCopyWith(_AuthorStats value, $Res Function(_AuthorStats) _then) = __$AuthorStatsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'user_id', fromJson: intFromJson, defaultValue: 0) int userId,@JsonKey(name: 'video_count', fromJson: intFromJson, defaultValue: 0) int? videoCount,@JsonKey(name: 'post_count', fromJson: intFromJson, defaultValue: 0) int? postCount,@JsonKey(name: 'followers', fromJson: intFromJson, defaultValue: 0) int? followers,@JsonKey(name: 'following', fromJson: intFromJson, defaultValue: 0) int? following,@JsonKey(name: 'like_count', fromJson: intFromJson, defaultValue: 0) int? likeCount,@JsonKey(name: 'collect_count', fromJson: intFromJson, defaultValue: 0) int? collectCount,@JsonKey(name: 'view_count', fromJson: intFromJson, defaultValue: 0) int? viewCount,@JsonKey(name: 'comment_count', fromJson: intFromJson, defaultValue: 0) int? commentCount,@JsonKey(name: 'history_count', fromJson: intFromJson, defaultValue: 0) int? historyCount
});




}
/// @nodoc
class __$AuthorStatsCopyWithImpl<$Res>
    implements _$AuthorStatsCopyWith<$Res> {
  __$AuthorStatsCopyWithImpl(this._self, this._then);

  final _AuthorStats _self;
  final $Res Function(_AuthorStats) _then;

/// Create a copy of AuthorStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = null,Object? videoCount = freezed,Object? postCount = freezed,Object? followers = freezed,Object? following = freezed,Object? likeCount = freezed,Object? collectCount = freezed,Object? viewCount = freezed,Object? commentCount = freezed,Object? historyCount = freezed,}) {
  return _then(_AuthorStats(
userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int,videoCount: freezed == videoCount ? _self.videoCount : videoCount // ignore: cast_nullable_to_non_nullable
as int?,postCount: freezed == postCount ? _self.postCount : postCount // ignore: cast_nullable_to_non_nullable
as int?,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,following: freezed == following ? _self.following : following // ignore: cast_nullable_to_non_nullable
as int?,likeCount: freezed == likeCount ? _self.likeCount : likeCount // ignore: cast_nullable_to_non_nullable
as int?,collectCount: freezed == collectCount ? _self.collectCount : collectCount // ignore: cast_nullable_to_non_nullable
as int?,viewCount: freezed == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int?,commentCount: freezed == commentCount ? _self.commentCount : commentCount // ignore: cast_nullable_to_non_nullable
as int?,historyCount: freezed == historyCount ? _self.historyCount : historyCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$HistoryItem {

@JsonKey(fromJson: intFromJson, defaultValue: 0) int get id;@JsonKey(name: 'video_id', fromJson: stringFromJson) String? get videoId;@JsonKey(fromJson: stringFromJson) String? get title;@JsonKey(fromJson: stringFromJson) String? get cover;@JsonKey(name: 'last_ep') int? get lastEp;@JsonKey(name: 'category_name', fromJson: stringFromJson) String? get categoryName;@JsonKey(name: 'updated_at', fromJson: stringFromJson) String? get updatedAt;
/// Create a copy of HistoryItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HistoryItemCopyWith<HistoryItem> get copyWith => _$HistoryItemCopyWithImpl<HistoryItem>(this as HistoryItem, _$identity);

  /// Serializes this HistoryItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HistoryItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HistoryItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.videoId, _this.videoId) || other.videoId == _this.videoId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.cover, _this.cover) || other.cover == _this.cover)&&(identical(other.lastEp, _this.lastEp) || other.lastEp == _this.lastEp)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HistoryItem;
  return Object.hash(runtimeType,_this.id,_this.videoId,_this.title,_this.cover,_this.lastEp,_this.categoryName,_this.updatedAt);
}

@override
String toString() {
  final _this = this as HistoryItem;
  return 'HistoryItem(id: ${_this.id}, videoId: ${_this.videoId}, title: ${_this.title}, cover: ${_this.cover}, lastEp: ${_this.lastEp}, categoryName: ${_this.categoryName}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $HistoryItemCopyWith<$Res>  {
  factory $HistoryItemCopyWith(HistoryItem value, $Res Function(HistoryItem) _then) = _$HistoryItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,@JsonKey(fromJson: stringFromJson) String? title,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(name: 'last_ep') int? lastEp,@JsonKey(name: 'category_name', fromJson: stringFromJson) String? categoryName,@JsonKey(name: 'updated_at', fromJson: stringFromJson) String? updatedAt
});




}
/// @nodoc
class _$HistoryItemCopyWithImpl<$Res>
    implements $HistoryItemCopyWith<$Res> {
  _$HistoryItemCopyWithImpl(this._self, this._then);

  final HistoryItem _self;
  final $Res Function(HistoryItem) _then;

/// Create a copy of HistoryItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? videoId = freezed,Object? title = freezed,Object? cover = freezed,Object? lastEp = freezed,Object? categoryName = freezed,Object? updatedAt = freezed,}) {
  return _then(HistoryItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,videoId: freezed == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,lastEp: freezed == lastEp ? _self.lastEp : lastEp // ignore: cast_nullable_to_non_nullable
as int?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HistoryItem].
extension HistoryItemPatterns on HistoryItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HistoryItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HistoryItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HistoryItem value)  $default,){
final _that = this;
switch (_that) {
case _HistoryItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HistoryItem value)?  $default,){
final _that = this;
switch (_that) {
case _HistoryItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(name: 'last_ep')  int? lastEp, @JsonKey(name: 'category_name', fromJson: stringFromJson)  String? categoryName, @JsonKey(name: 'updated_at', fromJson: stringFromJson)  String? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HistoryItem() when $default != null:
return $default(_that.id,_that.videoId,_that.title,_that.cover,_that.lastEp,_that.categoryName,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(name: 'last_ep')  int? lastEp, @JsonKey(name: 'category_name', fromJson: stringFromJson)  String? categoryName, @JsonKey(name: 'updated_at', fromJson: stringFromJson)  String? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _HistoryItem():
return $default(_that.id,_that.videoId,_that.title,_that.cover,_that.lastEp,_that.categoryName,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(name: 'video_id', fromJson: stringFromJson)  String? videoId, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? cover, @JsonKey(name: 'last_ep')  int? lastEp, @JsonKey(name: 'category_name', fromJson: stringFromJson)  String? categoryName, @JsonKey(name: 'updated_at', fromJson: stringFromJson)  String? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _HistoryItem() when $default != null:
return $default(_that.id,_that.videoId,_that.title,_that.cover,_that.lastEp,_that.categoryName,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HistoryItem implements HistoryItem {
  const _HistoryItem({@JsonKey(fromJson: intFromJson, defaultValue: 0) required this.id, @JsonKey(name: 'video_id', fromJson: stringFromJson) this.videoId, @JsonKey(fromJson: stringFromJson) this.title, @JsonKey(fromJson: stringFromJson) this.cover, @JsonKey(name: 'last_ep') this.lastEp, @JsonKey(name: 'category_name', fromJson: stringFromJson) this.categoryName, @JsonKey(name: 'updated_at', fromJson: stringFromJson) this.updatedAt});
  factory _HistoryItem.fromJson(Map<String, dynamic> json) => _$HistoryItemFromJson(json);

@override@JsonKey(fromJson: intFromJson, defaultValue: 0) final  int id;
@override@JsonKey(name: 'video_id', fromJson: stringFromJson) final  String? videoId;
@override@JsonKey(fromJson: stringFromJson) final  String? title;
@override@JsonKey(fromJson: stringFromJson) final  String? cover;
@override@JsonKey(name: 'last_ep') final  int? lastEp;
@override@JsonKey(name: 'category_name', fromJson: stringFromJson) final  String? categoryName;
@override@JsonKey(name: 'updated_at', fromJson: stringFromJson) final  String? updatedAt;

/// Create a copy of HistoryItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HistoryItemCopyWith<_HistoryItem> get copyWith => __$HistoryItemCopyWithImpl<_HistoryItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HistoryItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HistoryItem&&(identical(other.id, id) || other.id == id)&&(identical(other.videoId, videoId) || other.videoId == videoId)&&(identical(other.title, title) || other.title == title)&&(identical(other.cover, cover) || other.cover == cover)&&(identical(other.lastEp, lastEp) || other.lastEp == lastEp)&&(identical(other.categoryName, categoryName) || other.categoryName == categoryName)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,videoId,title,cover,lastEp,categoryName,updatedAt);
}

@override
String toString() {
    return 'HistoryItem(id: $id, videoId: $videoId, title: $title, cover: $cover, lastEp: $lastEp, categoryName: $categoryName, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$HistoryItemCopyWith<$Res> implements $HistoryItemCopyWith<$Res> {
  factory _$HistoryItemCopyWith(_HistoryItem value, $Res Function(_HistoryItem) _then) = __$HistoryItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(name: 'video_id', fromJson: stringFromJson) String? videoId,@JsonKey(fromJson: stringFromJson) String? title,@JsonKey(fromJson: stringFromJson) String? cover,@JsonKey(name: 'last_ep') int? lastEp,@JsonKey(name: 'category_name', fromJson: stringFromJson) String? categoryName,@JsonKey(name: 'updated_at', fromJson: stringFromJson) String? updatedAt
});




}
/// @nodoc
class __$HistoryItemCopyWithImpl<$Res>
    implements _$HistoryItemCopyWith<$Res> {
  __$HistoryItemCopyWithImpl(this._self, this._then);

  final _HistoryItem _self;
  final $Res Function(_HistoryItem) _then;

/// Create a copy of HistoryItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? videoId = freezed,Object? title = freezed,Object? cover = freezed,Object? lastEp = freezed,Object? categoryName = freezed,Object? updatedAt = freezed,}) {
  return _then(_HistoryItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,videoId: freezed == videoId ? _self.videoId : videoId // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,cover: freezed == cover ? _self.cover : cover // ignore: cast_nullable_to_non_nullable
as String?,lastEp: freezed == lastEp ? _self.lastEp : lastEp // ignore: cast_nullable_to_non_nullable
as int?,categoryName: freezed == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CommentItem {

@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int get id;@JsonKey(fromJson: stringFromJson) String? get content;/// 兼容旧字段：与 content 同步填充
@JsonKey(fromJson: stringFromJson) String? get text;/// 用户展示名（user / user_name / nickname / username）
@JsonKey(fromJson: stringFromJson) String? get user;@JsonKey(name: 'user_name', fromJson: stringFromJson) String? get userName;@JsonKey(name: 'user_id', fromJson: intFromJson) int? get userId;@JsonKey(fromJson: stringFromJson) String? get avatar;@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? get avatarColor;@JsonKey(name: 'created_at', fromJson: stringFromJson) String? get createdAt;@JsonKey(fromJson: intFromJson) int? get likes;@JsonKey(name: 'is_liked', fromJson: boolFromJson) bool? get liked;@JsonKey(name: 'reply_to', fromJson: stringFromJson) String? get replyTo;@JsonKey(name: 'reply_to_id', fromJson: intFromJson) int? get replyToId;@JsonKey(fromJson: intFromJson) int? get ep;@JsonKey(defaultValue: <CommentItem>[]) List<CommentItem>? get replies;
/// Create a copy of CommentItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommentItemCopyWith<CommentItem> get copyWith => _$CommentItemCopyWithImpl<CommentItem>(this as CommentItem, _$identity);

  /// Serializes this CommentItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CommentItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CommentItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.content, _this.content) || other.content == _this.content)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.user, _this.user) || other.user == _this.user)&&(identical(other.userName, _this.userName) || other.userName == _this.userName)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.avatarColor, _this.avatarColor) || other.avatarColor == _this.avatarColor)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.likes, _this.likes) || other.likes == _this.likes)&&(identical(other.liked, _this.liked) || other.liked == _this.liked)&&(identical(other.replyTo, _this.replyTo) || other.replyTo == _this.replyTo)&&(identical(other.replyToId, _this.replyToId) || other.replyToId == _this.replyToId)&&(identical(other.ep, _this.ep) || other.ep == _this.ep)&&const DeepCollectionEquality().equals(other.replies, _this.replies));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CommentItem;
  return Object.hash(runtimeType,_this.id,_this.content,_this.text,_this.user,_this.userName,_this.userId,_this.avatar,_this.avatarColor,_this.createdAt,_this.likes,_this.liked,_this.replyTo,_this.replyToId,_this.ep,const DeepCollectionEquality().hash(_this.replies));
}

@override
String toString() {
  final _this = this as CommentItem;
  return 'CommentItem(id: ${_this.id}, content: ${_this.content}, text: ${_this.text}, user: ${_this.user}, userName: ${_this.userName}, userId: ${_this.userId}, avatar: ${_this.avatar}, avatarColor: ${_this.avatarColor}, createdAt: ${_this.createdAt}, likes: ${_this.likes}, liked: ${_this.liked}, replyTo: ${_this.replyTo}, replyToId: ${_this.replyToId}, ep: ${_this.ep}, replies: ${_this.replies})';
}


}

/// @nodoc
abstract mixin class $CommentItemCopyWith<$Res>  {
  factory $CommentItemCopyWith(CommentItem value, $Res Function(CommentItem) _then) = _$CommentItemCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(fromJson: stringFromJson) String? content,@JsonKey(fromJson: stringFromJson) String? text,@JsonKey(fromJson: stringFromJson) String? user,@JsonKey(name: 'user_name', fromJson: stringFromJson) String? userName,@JsonKey(name: 'user_id', fromJson: intFromJson) int? userId,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,@JsonKey(fromJson: intFromJson) int? likes,@JsonKey(name: 'is_liked', fromJson: boolFromJson) bool? liked,@JsonKey(name: 'reply_to', fromJson: stringFromJson) String? replyTo,@JsonKey(name: 'reply_to_id', fromJson: intFromJson) int? replyToId,@JsonKey(fromJson: intFromJson) int? ep,@JsonKey(defaultValue: <CommentItem>[]) List<CommentItem>? replies
});




}
/// @nodoc
class _$CommentItemCopyWithImpl<$Res>
    implements $CommentItemCopyWith<$Res> {
  _$CommentItemCopyWithImpl(this._self, this._then);

  final CommentItem _self;
  final $Res Function(CommentItem) _then;

/// Create a copy of CommentItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? content = freezed,Object? text = freezed,Object? user = freezed,Object? userName = freezed,Object? userId = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? createdAt = freezed,Object? likes = freezed,Object? liked = freezed,Object? replyTo = freezed,Object? replyToId = freezed,Object? ep = freezed,Object? replies = freezed,}) {
  return _then(CommentItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String?,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,likes: freezed == likes ? _self.likes : likes // ignore: cast_nullable_to_non_nullable
as int?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,replyTo: freezed == replyTo ? _self.replyTo : replyTo // ignore: cast_nullable_to_non_nullable
as String?,replyToId: freezed == replyToId ? _self.replyToId : replyToId // ignore: cast_nullable_to_non_nullable
as int?,ep: freezed == ep ? _self.ep : ep // ignore: cast_nullable_to_non_nullable
as int?,replies: freezed == replies ? _self.replies : replies // ignore: cast_nullable_to_non_nullable
as List<CommentItem>?,
  ));
}

}


/// Adds pattern-matching-related methods to [CommentItem].
extension CommentItemPatterns on CommentItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CommentItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CommentItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CommentItem value)  $default,){
final _that = this;
switch (_that) {
case _CommentItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CommentItem value)?  $default,){
final _that = this;
switch (_that) {
case _CommentItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(fromJson: stringFromJson)  String? text, @JsonKey(fromJson: stringFromJson)  String? user, @JsonKey(name: 'user_name', fromJson: stringFromJson)  String? userName, @JsonKey(name: 'user_id', fromJson: intFromJson)  int? userId, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt, @JsonKey(fromJson: intFromJson)  int? likes, @JsonKey(name: 'is_liked', fromJson: boolFromJson)  bool? liked, @JsonKey(name: 'reply_to', fromJson: stringFromJson)  String? replyTo, @JsonKey(name: 'reply_to_id', fromJson: intFromJson)  int? replyToId, @JsonKey(fromJson: intFromJson)  int? ep, @JsonKey(defaultValue: <CommentItem>[])  List<CommentItem>? replies)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CommentItem() when $default != null:
return $default(_that.id,_that.content,_that.text,_that.user,_that.userName,_that.userId,_that.avatar,_that.avatarColor,_that.createdAt,_that.likes,_that.liked,_that.replyTo,_that.replyToId,_that.ep,_that.replies);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(fromJson: stringFromJson)  String? text, @JsonKey(fromJson: stringFromJson)  String? user, @JsonKey(name: 'user_name', fromJson: stringFromJson)  String? userName, @JsonKey(name: 'user_id', fromJson: intFromJson)  int? userId, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt, @JsonKey(fromJson: intFromJson)  int? likes, @JsonKey(name: 'is_liked', fromJson: boolFromJson)  bool? liked, @JsonKey(name: 'reply_to', fromJson: stringFromJson)  String? replyTo, @JsonKey(name: 'reply_to_id', fromJson: intFromJson)  int? replyToId, @JsonKey(fromJson: intFromJson)  int? ep, @JsonKey(defaultValue: <CommentItem>[])  List<CommentItem>? replies)  $default,) {final _that = this;
switch (_that) {
case _CommentItem():
return $default(_that.id,_that.content,_that.text,_that.user,_that.userName,_that.userId,_that.avatar,_that.avatarColor,_that.createdAt,_that.likes,_that.liked,_that.replyTo,_that.replyToId,_that.ep,_that.replies);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0)  int id, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(fromJson: stringFromJson)  String? text, @JsonKey(fromJson: stringFromJson)  String? user, @JsonKey(name: 'user_name', fromJson: stringFromJson)  String? userName, @JsonKey(name: 'user_id', fromJson: intFromJson)  int? userId, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt, @JsonKey(fromJson: intFromJson)  int? likes, @JsonKey(name: 'is_liked', fromJson: boolFromJson)  bool? liked, @JsonKey(name: 'reply_to', fromJson: stringFromJson)  String? replyTo, @JsonKey(name: 'reply_to_id', fromJson: intFromJson)  int? replyToId, @JsonKey(fromJson: intFromJson)  int? ep, @JsonKey(defaultValue: <CommentItem>[])  List<CommentItem>? replies)?  $default,) {final _that = this;
switch (_that) {
case _CommentItem() when $default != null:
return $default(_that.id,_that.content,_that.text,_that.user,_that.userName,_that.userId,_that.avatar,_that.avatarColor,_that.createdAt,_that.likes,_that.liked,_that.replyTo,_that.replyToId,_that.ep,_that.replies);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CommentItem extends CommentItem {
  const _CommentItem({@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) required this.id, @JsonKey(fromJson: stringFromJson) this.content, @JsonKey(fromJson: stringFromJson) this.text, @JsonKey(fromJson: stringFromJson) this.user, @JsonKey(name: 'user_name', fromJson: stringFromJson) this.userName, @JsonKey(name: 'user_id', fromJson: intFromJson) this.userId, @JsonKey(fromJson: stringFromJson) this.avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson) this.avatarColor, @JsonKey(name: 'created_at', fromJson: stringFromJson) this.createdAt, @JsonKey(fromJson: intFromJson) this.likes, @JsonKey(name: 'is_liked', fromJson: boolFromJson) this.liked, @JsonKey(name: 'reply_to', fromJson: stringFromJson) this.replyTo, @JsonKey(name: 'reply_to_id', fromJson: intFromJson) this.replyToId, @JsonKey(fromJson: intFromJson) this.ep, @JsonKey(defaultValue: <CommentItem>[])  List<CommentItem>? replies}): _replies = replies,super._();
  factory _CommentItem.fromJson(Map<String, dynamic> json) => _$CommentItemFromJson(json);

@override@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) final  int id;
@override@JsonKey(fromJson: stringFromJson) final  String? content;
/// 兼容旧字段：与 content 同步填充
@override@JsonKey(fromJson: stringFromJson) final  String? text;
/// 用户展示名（user / user_name / nickname / username）
@override@JsonKey(fromJson: stringFromJson) final  String? user;
@override@JsonKey(name: 'user_name', fromJson: stringFromJson) final  String? userName;
@override@JsonKey(name: 'user_id', fromJson: intFromJson) final  int? userId;
@override@JsonKey(fromJson: stringFromJson) final  String? avatar;
@override@JsonKey(name: 'avatar_color', fromJson: stringFromJson) final  String? avatarColor;
@override@JsonKey(name: 'created_at', fromJson: stringFromJson) final  String? createdAt;
@override@JsonKey(fromJson: intFromJson) final  int? likes;
@override@JsonKey(name: 'is_liked', fromJson: boolFromJson) final  bool? liked;
@override@JsonKey(name: 'reply_to', fromJson: stringFromJson) final  String? replyTo;
@override@JsonKey(name: 'reply_to_id', fromJson: intFromJson) final  int? replyToId;
@override@JsonKey(fromJson: intFromJson) final  int? ep;
 final  List<CommentItem>? _replies;
@override@JsonKey(defaultValue: <CommentItem>[]) List<CommentItem>? get replies {
  final value = _replies;
  if (value == null) return null;
  if (_replies is EqualUnmodifiableListView) return _replies;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of CommentItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CommentItemCopyWith<_CommentItem> get copyWith => __$CommentItemCopyWithImpl<_CommentItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CommentItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CommentItem&&(identical(other.id, id) || other.id == id)&&(identical(other.content, content) || other.content == content)&&(identical(other.text, text) || other.text == text)&&(identical(other.user, user) || other.user == user)&&(identical(other.userName, userName) || other.userName == userName)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.avatarColor, avatarColor) || other.avatarColor == avatarColor)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.likes, likes) || other.likes == likes)&&(identical(other.liked, liked) || other.liked == liked)&&(identical(other.replyTo, replyTo) || other.replyTo == replyTo)&&(identical(other.replyToId, replyToId) || other.replyToId == replyToId)&&(identical(other.ep, ep) || other.ep == ep)&&const DeepCollectionEquality().equals(other.replies, _replies));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,content,text,user,userName,userId,avatar,avatarColor,createdAt,likes,liked,replyTo,replyToId,ep,const DeepCollectionEquality().hash(_replies));
}

@override
String toString() {
    return 'CommentItem(id: $id, content: $content, text: $text, user: $user, userName: $userName, userId: $userId, avatar: $avatar, avatarColor: $avatarColor, createdAt: $createdAt, likes: $likes, liked: $liked, replyTo: $replyTo, replyToId: $replyToId, ep: $ep, replies: $replies)';
}


}

/// @nodoc
abstract mixin class _$CommentItemCopyWith<$Res> implements $CommentItemCopyWith<$Res> {
  factory _$CommentItemCopyWith(_CommentItem value, $Res Function(_CommentItem) _then) = __$CommentItemCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id', fromJson: intFromJson, defaultValue: 0) int id,@JsonKey(fromJson: stringFromJson) String? content,@JsonKey(fromJson: stringFromJson) String? text,@JsonKey(fromJson: stringFromJson) String? user,@JsonKey(name: 'user_name', fromJson: stringFromJson) String? userName,@JsonKey(name: 'user_id', fromJson: intFromJson) int? userId,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt,@JsonKey(fromJson: intFromJson) int? likes,@JsonKey(name: 'is_liked', fromJson: boolFromJson) bool? liked,@JsonKey(name: 'reply_to', fromJson: stringFromJson) String? replyTo,@JsonKey(name: 'reply_to_id', fromJson: intFromJson) int? replyToId,@JsonKey(fromJson: intFromJson) int? ep,@JsonKey(defaultValue: <CommentItem>[]) List<CommentItem>? replies
});




}
/// @nodoc
class __$CommentItemCopyWithImpl<$Res>
    implements _$CommentItemCopyWith<$Res> {
  __$CommentItemCopyWithImpl(this._self, this._then);

  final _CommentItem _self;
  final $Res Function(_CommentItem) _then;

/// Create a copy of CommentItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? content = freezed,Object? text = freezed,Object? user = freezed,Object? userName = freezed,Object? userId = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? createdAt = freezed,Object? likes = freezed,Object? liked = freezed,Object? replyTo = freezed,Object? replyToId = freezed,Object? ep = freezed,Object? replies = freezed,}) {
  return _then(_CommentItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String?,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as int?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,likes: freezed == likes ? _self.likes : likes // ignore: cast_nullable_to_non_nullable
as int?,liked: freezed == liked ? _self.liked : liked // ignore: cast_nullable_to_non_nullable
as bool?,replyTo: freezed == replyTo ? _self.replyTo : replyTo // ignore: cast_nullable_to_non_nullable
as String?,replyToId: freezed == replyToId ? _self.replyToId : replyToId // ignore: cast_nullable_to_non_nullable
as int?,ep: freezed == ep ? _self.ep : ep // ignore: cast_nullable_to_non_nullable
as int?,replies: freezed == replies ? _self._replies : replies // ignore: cast_nullable_to_non_nullable
as List<CommentItem>?,
  ));
}


}


/// @nodoc
mixin _$FollowUser {

 int get id;@JsonKey(fromJson: stringFromJson) String? get nickname;@JsonKey(fromJson: stringFromJson) String? get avatar;@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? get avatarColor;@JsonKey(fromJson: stringFromJson) String? get sign;
/// Create a copy of FollowUser
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FollowUserCopyWith<FollowUser> get copyWith => _$FollowUserCopyWithImpl<FollowUser>(this as FollowUser, _$identity);

  /// Serializes this FollowUser to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FollowUser;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FollowUser&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.nickname, _this.nickname) || other.nickname == _this.nickname)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.avatarColor, _this.avatarColor) || other.avatarColor == _this.avatarColor)&&(identical(other.sign, _this.sign) || other.sign == _this.sign));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FollowUser;
  return Object.hash(runtimeType,_this.id,_this.nickname,_this.avatar,_this.avatarColor,_this.sign);
}

@override
String toString() {
  final _this = this as FollowUser;
  return 'FollowUser(id: ${_this.id}, nickname: ${_this.nickname}, avatar: ${_this.avatar}, avatarColor: ${_this.avatarColor}, sign: ${_this.sign})';
}


}

/// @nodoc
abstract mixin class $FollowUserCopyWith<$Res>  {
  factory $FollowUserCopyWith(FollowUser value, $Res Function(FollowUser) _then) = _$FollowUserCopyWithImpl;
@useResult
$Res call({
 int id,@JsonKey(fromJson: stringFromJson) String? nickname,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(fromJson: stringFromJson) String? sign
});




}
/// @nodoc
class _$FollowUserCopyWithImpl<$Res>
    implements $FollowUserCopyWith<$Res> {
  _$FollowUserCopyWithImpl(this._self, this._then);

  final FollowUser _self;
  final $Res Function(FollowUser) _then;

/// Create a copy of FollowUser
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nickname = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? sign = freezed,}) {
  return _then(FollowUser(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,sign: freezed == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FollowUser].
extension FollowUserPatterns on FollowUser {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FollowUser value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FollowUser() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FollowUser value)  $default,){
final _that = this;
switch (_that) {
case _FollowUser():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FollowUser value)?  $default,){
final _that = this;
switch (_that) {
case _FollowUser() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FollowUser() when $default != null:
return $default(_that.id,_that.nickname,_that.avatar,_that.avatarColor,_that.sign);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign)  $default,) {final _that = this;
switch (_that) {
case _FollowUser():
return $default(_that.id,_that.nickname,_that.avatar,_that.avatarColor,_that.sign);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id, @JsonKey(fromJson: stringFromJson)  String? nickname, @JsonKey(fromJson: stringFromJson)  String? avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson)  String? avatarColor, @JsonKey(fromJson: stringFromJson)  String? sign)?  $default,) {final _that = this;
switch (_that) {
case _FollowUser() when $default != null:
return $default(_that.id,_that.nickname,_that.avatar,_that.avatarColor,_that.sign);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FollowUser implements FollowUser {
  const _FollowUser({required this.id, @JsonKey(fromJson: stringFromJson) this.nickname, @JsonKey(fromJson: stringFromJson) this.avatar, @JsonKey(name: 'avatar_color', fromJson: stringFromJson) this.avatarColor, @JsonKey(fromJson: stringFromJson) this.sign});
  factory _FollowUser.fromJson(Map<String, dynamic> json) => _$FollowUserFromJson(json);

@override final  int id;
@override@JsonKey(fromJson: stringFromJson) final  String? nickname;
@override@JsonKey(fromJson: stringFromJson) final  String? avatar;
@override@JsonKey(name: 'avatar_color', fromJson: stringFromJson) final  String? avatarColor;
@override@JsonKey(fromJson: stringFromJson) final  String? sign;

/// Create a copy of FollowUser
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FollowUserCopyWith<_FollowUser> get copyWith => __$FollowUserCopyWithImpl<_FollowUser>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FollowUserToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FollowUser&&(identical(other.id, id) || other.id == id)&&(identical(other.nickname, nickname) || other.nickname == nickname)&&(identical(other.avatar, avatar) || other.avatar == avatar)&&(identical(other.avatarColor, avatarColor) || other.avatarColor == avatarColor)&&(identical(other.sign, sign) || other.sign == sign));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,nickname,avatar,avatarColor,sign);
}

@override
String toString() {
    return 'FollowUser(id: $id, nickname: $nickname, avatar: $avatar, avatarColor: $avatarColor, sign: $sign)';
}


}

/// @nodoc
abstract mixin class _$FollowUserCopyWith<$Res> implements $FollowUserCopyWith<$Res> {
  factory _$FollowUserCopyWith(_FollowUser value, $Res Function(_FollowUser) _then) = __$FollowUserCopyWithImpl;
@override @useResult
$Res call({
 int id,@JsonKey(fromJson: stringFromJson) String? nickname,@JsonKey(fromJson: stringFromJson) String? avatar,@JsonKey(name: 'avatar_color', fromJson: stringFromJson) String? avatarColor,@JsonKey(fromJson: stringFromJson) String? sign
});




}
/// @nodoc
class __$FollowUserCopyWithImpl<$Res>
    implements _$FollowUserCopyWith<$Res> {
  __$FollowUserCopyWithImpl(this._self, this._then);

  final _FollowUser _self;
  final $Res Function(_FollowUser) _then;

/// Create a copy of FollowUser
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nickname = freezed,Object? avatar = freezed,Object? avatarColor = freezed,Object? sign = freezed,}) {
  return _then(_FollowUser(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,nickname: freezed == nickname ? _self.nickname : nickname // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarColor: freezed == avatarColor ? _self.avatarColor : avatarColor // ignore: cast_nullable_to_non_nullable
as String?,sign: freezed == sign ? _self.sign : sign // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MessageItem {

 int get id;@JsonKey(fromJson: stringFromJson) String? get title;@JsonKey(fromJson: stringFromJson) String? get content;@JsonKey(name: 'created_at', fromJson: stringFromJson) String? get createdAt; bool? get read;
/// Create a copy of MessageItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessageItemCopyWith<MessageItem> get copyWith => _$MessageItemCopyWithImpl<MessageItem>(this as MessageItem, _$identity);

  /// Serializes this MessageItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MessageItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessageItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.content, _this.content) || other.content == _this.content)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.read, _this.read) || other.read == _this.read));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MessageItem;
  return Object.hash(runtimeType,_this.id,_this.title,_this.content,_this.createdAt,_this.read);
}

@override
String toString() {
  final _this = this as MessageItem;
  return 'MessageItem(id: ${_this.id}, title: ${_this.title}, content: ${_this.content}, createdAt: ${_this.createdAt}, read: ${_this.read})';
}


}

/// @nodoc
abstract mixin class $MessageItemCopyWith<$Res>  {
  factory $MessageItemCopyWith(MessageItem value, $Res Function(MessageItem) _then) = _$MessageItemCopyWithImpl;
@useResult
$Res call({
 int id,@JsonKey(fromJson: stringFromJson) String? title,@JsonKey(fromJson: stringFromJson) String? content,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt, bool? read
});




}
/// @nodoc
class _$MessageItemCopyWithImpl<$Res>
    implements $MessageItemCopyWith<$Res> {
  _$MessageItemCopyWithImpl(this._self, this._then);

  final MessageItem _self;
  final $Res Function(MessageItem) _then;

/// Create a copy of MessageItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = freezed,Object? content = freezed,Object? createdAt = freezed,Object? read = freezed,}) {
  return _then(MessageItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,read: freezed == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [MessageItem].
extension MessageItemPatterns on MessageItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MessageItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MessageItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MessageItem value)  $default,){
final _that = this;
switch (_that) {
case _MessageItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MessageItem value)?  $default,){
final _that = this;
switch (_that) {
case _MessageItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt,  bool? read)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MessageItem() when $default != null:
return $default(_that.id,_that.title,_that.content,_that.createdAt,_that.read);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt,  bool? read)  $default,) {final _that = this;
switch (_that) {
case _MessageItem():
return $default(_that.id,_that.title,_that.content,_that.createdAt,_that.read);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id, @JsonKey(fromJson: stringFromJson)  String? title, @JsonKey(fromJson: stringFromJson)  String? content, @JsonKey(name: 'created_at', fromJson: stringFromJson)  String? createdAt,  bool? read)?  $default,) {final _that = this;
switch (_that) {
case _MessageItem() when $default != null:
return $default(_that.id,_that.title,_that.content,_that.createdAt,_that.read);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MessageItem implements MessageItem {
  const _MessageItem({required this.id, @JsonKey(fromJson: stringFromJson) this.title, @JsonKey(fromJson: stringFromJson) this.content, @JsonKey(name: 'created_at', fromJson: stringFromJson) this.createdAt, this.read});
  factory _MessageItem.fromJson(Map<String, dynamic> json) => _$MessageItemFromJson(json);

@override final  int id;
@override@JsonKey(fromJson: stringFromJson) final  String? title;
@override@JsonKey(fromJson: stringFromJson) final  String? content;
@override@JsonKey(name: 'created_at', fromJson: stringFromJson) final  String? createdAt;
@override final  bool? read;

/// Create a copy of MessageItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MessageItemCopyWith<_MessageItem> get copyWith => __$MessageItemCopyWithImpl<_MessageItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MessageItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MessageItem&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.content, content) || other.content == content)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.read, read) || other.read == read));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,content,createdAt,read);
}

@override
String toString() {
    return 'MessageItem(id: $id, title: $title, content: $content, createdAt: $createdAt, read: $read)';
}


}

/// @nodoc
abstract mixin class _$MessageItemCopyWith<$Res> implements $MessageItemCopyWith<$Res> {
  factory _$MessageItemCopyWith(_MessageItem value, $Res Function(_MessageItem) _then) = __$MessageItemCopyWithImpl;
@override @useResult
$Res call({
 int id,@JsonKey(fromJson: stringFromJson) String? title,@JsonKey(fromJson: stringFromJson) String? content,@JsonKey(name: 'created_at', fromJson: stringFromJson) String? createdAt, bool? read
});




}
/// @nodoc
class __$MessageItemCopyWithImpl<$Res>
    implements _$MessageItemCopyWith<$Res> {
  __$MessageItemCopyWithImpl(this._self, this._then);

  final _MessageItem _self;
  final $Res Function(_MessageItem) _then;

/// Create a copy of MessageItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = freezed,Object? content = freezed,Object? createdAt = freezed,Object? read = freezed,}) {
  return _then(_MessageItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as String?,read: freezed == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$SuggestResult {

@JsonKey(defaultValue: <String>[]) List<String>? get words;@JsonKey(defaultValue: <String>[]) List<String>? get tags;@JsonKey(defaultValue: <VideoCard>[]) List<VideoCard>? get content;
/// Create a copy of SuggestResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SuggestResultCopyWith<SuggestResult> get copyWith => _$SuggestResultCopyWithImpl<SuggestResult>(this as SuggestResult, _$identity);

  /// Serializes this SuggestResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SuggestResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SuggestResult&&const DeepCollectionEquality().equals(other.words, _this.words)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&const DeepCollectionEquality().equals(other.content, _this.content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SuggestResult;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.words),const DeepCollectionEquality().hash(_this.tags),const DeepCollectionEquality().hash(_this.content));
}

@override
String toString() {
  final _this = this as SuggestResult;
  return 'SuggestResult(words: ${_this.words}, tags: ${_this.tags}, content: ${_this.content})';
}


}

/// @nodoc
abstract mixin class $SuggestResultCopyWith<$Res>  {
  factory $SuggestResultCopyWith(SuggestResult value, $Res Function(SuggestResult) _then) = _$SuggestResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(defaultValue: <String>[]) List<String>? words,@JsonKey(defaultValue: <String>[]) List<String>? tags,@JsonKey(defaultValue: <VideoCard>[]) List<VideoCard>? content
});




}
/// @nodoc
class _$SuggestResultCopyWithImpl<$Res>
    implements $SuggestResultCopyWith<$Res> {
  _$SuggestResultCopyWithImpl(this._self, this._then);

  final SuggestResult _self;
  final $Res Function(SuggestResult) _then;

/// Create a copy of SuggestResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? words = freezed,Object? tags = freezed,Object? content = freezed,}) {
  return _then(SuggestResult(
words: freezed == words ? _self.words : words // ignore: cast_nullable_to_non_nullable
as List<String>?,tags: freezed == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}

}


/// Adds pattern-matching-related methods to [SuggestResult].
extension SuggestResultPatterns on SuggestResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SuggestResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SuggestResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SuggestResult value)  $default,){
final _that = this;
switch (_that) {
case _SuggestResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SuggestResult value)?  $default,){
final _that = this;
switch (_that) {
case _SuggestResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: <String>[])  List<String>? words, @JsonKey(defaultValue: <String>[])  List<String>? tags, @JsonKey(defaultValue: <VideoCard>[])  List<VideoCard>? content)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SuggestResult() when $default != null:
return $default(_that.words,_that.tags,_that.content);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(defaultValue: <String>[])  List<String>? words, @JsonKey(defaultValue: <String>[])  List<String>? tags, @JsonKey(defaultValue: <VideoCard>[])  List<VideoCard>? content)  $default,) {final _that = this;
switch (_that) {
case _SuggestResult():
return $default(_that.words,_that.tags,_that.content);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(defaultValue: <String>[])  List<String>? words, @JsonKey(defaultValue: <String>[])  List<String>? tags, @JsonKey(defaultValue: <VideoCard>[])  List<VideoCard>? content)?  $default,) {final _that = this;
switch (_that) {
case _SuggestResult() when $default != null:
return $default(_that.words,_that.tags,_that.content);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SuggestResult implements SuggestResult {
  const _SuggestResult({@JsonKey(defaultValue: <String>[])  List<String>? words, @JsonKey(defaultValue: <String>[])  List<String>? tags, @JsonKey(defaultValue: <VideoCard>[])  List<VideoCard>? content}): _words = words,_tags = tags,_content = content;
  factory _SuggestResult.fromJson(Map<String, dynamic> json) => _$SuggestResultFromJson(json);

 final  List<String>? _words;
@override@JsonKey(defaultValue: <String>[]) List<String>? get words {
  final value = _words;
  if (value == null) return null;
  if (_words is EqualUnmodifiableListView) return _words;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<String>? _tags;
@override@JsonKey(defaultValue: <String>[]) List<String>? get tags {
  final value = _tags;
  if (value == null) return null;
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<VideoCard>? _content;
@override@JsonKey(defaultValue: <VideoCard>[]) List<VideoCard>? get content {
  final value = _content;
  if (value == null) return null;
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of SuggestResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuggestResultCopyWith<_SuggestResult> get copyWith => __$SuggestResultCopyWithImpl<_SuggestResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SuggestResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SuggestResult&&const DeepCollectionEquality().equals(other.words, _words)&&const DeepCollectionEquality().equals(other.tags, _tags)&&const DeepCollectionEquality().equals(other.content, _content));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_words),const DeepCollectionEquality().hash(_tags),const DeepCollectionEquality().hash(_content));
}

@override
String toString() {
    return 'SuggestResult(words: $words, tags: $tags, content: $content)';
}


}

/// @nodoc
abstract mixin class _$SuggestResultCopyWith<$Res> implements $SuggestResultCopyWith<$Res> {
  factory _$SuggestResultCopyWith(_SuggestResult value, $Res Function(_SuggestResult) _then) = __$SuggestResultCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(defaultValue: <String>[]) List<String>? words,@JsonKey(defaultValue: <String>[]) List<String>? tags,@JsonKey(defaultValue: <VideoCard>[]) List<VideoCard>? content
});




}
/// @nodoc
class __$SuggestResultCopyWithImpl<$Res>
    implements _$SuggestResultCopyWith<$Res> {
  __$SuggestResultCopyWithImpl(this._self, this._then);

  final _SuggestResult _self;
  final $Res Function(_SuggestResult) _then;

/// Create a copy of SuggestResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? words = freezed,Object? tags = freezed,Object? content = freezed,}) {
  return _then(_SuggestResult(
words: freezed == words ? _self._words : words // ignore: cast_nullable_to_non_nullable
as List<String>?,tags: freezed == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>?,content: freezed == content ? _self._content : content // ignore: cast_nullable_to_non_nullable
as List<VideoCard>?,
  ));
}


}


/// @nodoc
mixin _$SiteConfig {

@JsonKey(name: 'site_name', fromJson: stringFromJson) String? get siteName;@JsonKey(fromJson: stringFromJson) String? get logo;@JsonKey(name: 'cdn_host', fromJson: stringFromJson) String? get cdnHost;@JsonKey(name: 'api_base', fromJson: stringFromJson) String? get apiBase;@JsonKey(name: 'cover_key', fromJson: stringFromJson) String? get coverKey;@JsonKey(name: 'cover_iv', fromJson: stringFromJson) String? get coverIv;
/// Create a copy of SiteConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiteConfigCopyWith<SiteConfig> get copyWith => _$SiteConfigCopyWithImpl<SiteConfig>(this as SiteConfig, _$identity);

  /// Serializes this SiteConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SiteConfig;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SiteConfig&&(identical(other.siteName, _this.siteName) || other.siteName == _this.siteName)&&(identical(other.logo, _this.logo) || other.logo == _this.logo)&&(identical(other.cdnHost, _this.cdnHost) || other.cdnHost == _this.cdnHost)&&(identical(other.apiBase, _this.apiBase) || other.apiBase == _this.apiBase)&&(identical(other.coverKey, _this.coverKey) || other.coverKey == _this.coverKey)&&(identical(other.coverIv, _this.coverIv) || other.coverIv == _this.coverIv));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SiteConfig;
  return Object.hash(runtimeType,_this.siteName,_this.logo,_this.cdnHost,_this.apiBase,_this.coverKey,_this.coverIv);
}

@override
String toString() {
  final _this = this as SiteConfig;
  return 'SiteConfig(siteName: ${_this.siteName}, logo: ${_this.logo}, cdnHost: ${_this.cdnHost}, apiBase: ${_this.apiBase}, coverKey: ${_this.coverKey}, coverIv: ${_this.coverIv})';
}


}

/// @nodoc
abstract mixin class $SiteConfigCopyWith<$Res>  {
  factory $SiteConfigCopyWith(SiteConfig value, $Res Function(SiteConfig) _then) = _$SiteConfigCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'site_name', fromJson: stringFromJson) String? siteName,@JsonKey(fromJson: stringFromJson) String? logo,@JsonKey(name: 'cdn_host', fromJson: stringFromJson) String? cdnHost,@JsonKey(name: 'api_base', fromJson: stringFromJson) String? apiBase,@JsonKey(name: 'cover_key', fromJson: stringFromJson) String? coverKey,@JsonKey(name: 'cover_iv', fromJson: stringFromJson) String? coverIv
});




}
/// @nodoc
class _$SiteConfigCopyWithImpl<$Res>
    implements $SiteConfigCopyWith<$Res> {
  _$SiteConfigCopyWithImpl(this._self, this._then);

  final SiteConfig _self;
  final $Res Function(SiteConfig) _then;

/// Create a copy of SiteConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? siteName = freezed,Object? logo = freezed,Object? cdnHost = freezed,Object? apiBase = freezed,Object? coverKey = freezed,Object? coverIv = freezed,}) {
  return _then(SiteConfig(
siteName: freezed == siteName ? _self.siteName : siteName // ignore: cast_nullable_to_non_nullable
as String?,logo: freezed == logo ? _self.logo : logo // ignore: cast_nullable_to_non_nullable
as String?,cdnHost: freezed == cdnHost ? _self.cdnHost : cdnHost // ignore: cast_nullable_to_non_nullable
as String?,apiBase: freezed == apiBase ? _self.apiBase : apiBase // ignore: cast_nullable_to_non_nullable
as String?,coverKey: freezed == coverKey ? _self.coverKey : coverKey // ignore: cast_nullable_to_non_nullable
as String?,coverIv: freezed == coverIv ? _self.coverIv : coverIv // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SiteConfig].
extension SiteConfigPatterns on SiteConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SiteConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SiteConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SiteConfig value)  $default,){
final _that = this;
switch (_that) {
case _SiteConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SiteConfig value)?  $default,){
final _that = this;
switch (_that) {
case _SiteConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'site_name', fromJson: stringFromJson)  String? siteName, @JsonKey(fromJson: stringFromJson)  String? logo, @JsonKey(name: 'cdn_host', fromJson: stringFromJson)  String? cdnHost, @JsonKey(name: 'api_base', fromJson: stringFromJson)  String? apiBase, @JsonKey(name: 'cover_key', fromJson: stringFromJson)  String? coverKey, @JsonKey(name: 'cover_iv', fromJson: stringFromJson)  String? coverIv)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SiteConfig() when $default != null:
return $default(_that.siteName,_that.logo,_that.cdnHost,_that.apiBase,_that.coverKey,_that.coverIv);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'site_name', fromJson: stringFromJson)  String? siteName, @JsonKey(fromJson: stringFromJson)  String? logo, @JsonKey(name: 'cdn_host', fromJson: stringFromJson)  String? cdnHost, @JsonKey(name: 'api_base', fromJson: stringFromJson)  String? apiBase, @JsonKey(name: 'cover_key', fromJson: stringFromJson)  String? coverKey, @JsonKey(name: 'cover_iv', fromJson: stringFromJson)  String? coverIv)  $default,) {final _that = this;
switch (_that) {
case _SiteConfig():
return $default(_that.siteName,_that.logo,_that.cdnHost,_that.apiBase,_that.coverKey,_that.coverIv);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'site_name', fromJson: stringFromJson)  String? siteName, @JsonKey(fromJson: stringFromJson)  String? logo, @JsonKey(name: 'cdn_host', fromJson: stringFromJson)  String? cdnHost, @JsonKey(name: 'api_base', fromJson: stringFromJson)  String? apiBase, @JsonKey(name: 'cover_key', fromJson: stringFromJson)  String? coverKey, @JsonKey(name: 'cover_iv', fromJson: stringFromJson)  String? coverIv)?  $default,) {final _that = this;
switch (_that) {
case _SiteConfig() when $default != null:
return $default(_that.siteName,_that.logo,_that.cdnHost,_that.apiBase,_that.coverKey,_that.coverIv);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SiteConfig implements SiteConfig {
  const _SiteConfig({@JsonKey(name: 'site_name', fromJson: stringFromJson) this.siteName, @JsonKey(fromJson: stringFromJson) this.logo, @JsonKey(name: 'cdn_host', fromJson: stringFromJson) this.cdnHost, @JsonKey(name: 'api_base', fromJson: stringFromJson) this.apiBase, @JsonKey(name: 'cover_key', fromJson: stringFromJson) this.coverKey, @JsonKey(name: 'cover_iv', fromJson: stringFromJson) this.coverIv});
  factory _SiteConfig.fromJson(Map<String, dynamic> json) => _$SiteConfigFromJson(json);

@override@JsonKey(name: 'site_name', fromJson: stringFromJson) final  String? siteName;
@override@JsonKey(fromJson: stringFromJson) final  String? logo;
@override@JsonKey(name: 'cdn_host', fromJson: stringFromJson) final  String? cdnHost;
@override@JsonKey(name: 'api_base', fromJson: stringFromJson) final  String? apiBase;
@override@JsonKey(name: 'cover_key', fromJson: stringFromJson) final  String? coverKey;
@override@JsonKey(name: 'cover_iv', fromJson: stringFromJson) final  String? coverIv;

/// Create a copy of SiteConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiteConfigCopyWith<_SiteConfig> get copyWith => __$SiteConfigCopyWithImpl<_SiteConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiteConfigToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SiteConfig&&(identical(other.siteName, siteName) || other.siteName == siteName)&&(identical(other.logo, logo) || other.logo == logo)&&(identical(other.cdnHost, cdnHost) || other.cdnHost == cdnHost)&&(identical(other.apiBase, apiBase) || other.apiBase == apiBase)&&(identical(other.coverKey, coverKey) || other.coverKey == coverKey)&&(identical(other.coverIv, coverIv) || other.coverIv == coverIv));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,siteName,logo,cdnHost,apiBase,coverKey,coverIv);
}

@override
String toString() {
    return 'SiteConfig(siteName: $siteName, logo: $logo, cdnHost: $cdnHost, apiBase: $apiBase, coverKey: $coverKey, coverIv: $coverIv)';
}


}

/// @nodoc
abstract mixin class _$SiteConfigCopyWith<$Res> implements $SiteConfigCopyWith<$Res> {
  factory _$SiteConfigCopyWith(_SiteConfig value, $Res Function(_SiteConfig) _then) = __$SiteConfigCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'site_name', fromJson: stringFromJson) String? siteName,@JsonKey(fromJson: stringFromJson) String? logo,@JsonKey(name: 'cdn_host', fromJson: stringFromJson) String? cdnHost,@JsonKey(name: 'api_base', fromJson: stringFromJson) String? apiBase,@JsonKey(name: 'cover_key', fromJson: stringFromJson) String? coverKey,@JsonKey(name: 'cover_iv', fromJson: stringFromJson) String? coverIv
});




}
/// @nodoc
class __$SiteConfigCopyWithImpl<$Res>
    implements _$SiteConfigCopyWith<$Res> {
  __$SiteConfigCopyWithImpl(this._self, this._then);

  final _SiteConfig _self;
  final $Res Function(_SiteConfig) _then;

/// Create a copy of SiteConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? siteName = freezed,Object? logo = freezed,Object? cdnHost = freezed,Object? apiBase = freezed,Object? coverKey = freezed,Object? coverIv = freezed,}) {
  return _then(_SiteConfig(
siteName: freezed == siteName ? _self.siteName : siteName // ignore: cast_nullable_to_non_nullable
as String?,logo: freezed == logo ? _self.logo : logo // ignore: cast_nullable_to_non_nullable
as String?,cdnHost: freezed == cdnHost ? _self.cdnHost : cdnHost // ignore: cast_nullable_to_non_nullable
as String?,apiBase: freezed == apiBase ? _self.apiBase : apiBase // ignore: cast_nullable_to_non_nullable
as String?,coverKey: freezed == coverKey ? _self.coverKey : coverKey // ignore: cast_nullable_to_non_nullable
as String?,coverIv: freezed == coverIv ? _self.coverIv : coverIv // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on

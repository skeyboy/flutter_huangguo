// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detail_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 详情

@ProviderFor(videoDetail)
final videoDetailProvider = VideoDetailFamily._();

/// 详情

final class VideoDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<VideoDetail>,
          VideoDetail,
          FutureOr<VideoDetail>
        >
    with $FutureModifier<VideoDetail>, $FutureProvider<VideoDetail> {
  /// 详情
  VideoDetailProvider._({
    required VideoDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'videoDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$videoDetailHash();

  @override
  String toString() {
    return r'videoDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VideoDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VideoDetail> create(Ref ref) {
    final argument = this.argument as String;
    return videoDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VideoDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$videoDetailHash() => r'bb6b6176ee06e9fee780d3b2942d6d9f36318f0a';

/// 详情

final class VideoDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VideoDetail>, String> {
  VideoDetailFamily._()
    : super(
        retry: null,
        name: r'videoDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 详情

  VideoDetailProvider call(String id) =>
      VideoDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'videoDetailProvider';
}

/// 播放信息（riverpod 状态，供播放器页面消费）

@ProviderFor(playbackInfo)
final playbackInfoProvider = PlaybackInfoFamily._();

/// 播放信息（riverpod 状态，供播放器页面消费）

final class PlaybackInfoProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlaybackInfo>,
          PlaybackInfo,
          FutureOr<PlaybackInfo>
        >
    with $FutureModifier<PlaybackInfo>, $FutureProvider<PlaybackInfo> {
  /// 播放信息（riverpod 状态，供播放器页面消费）
  PlaybackInfoProvider._({
    required PlaybackInfoFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'playbackInfoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playbackInfoHash();

  @override
  String toString() {
    return r'playbackInfoProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<PlaybackInfo> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PlaybackInfo> create(Ref ref) {
    final argument = this.argument as (String, int);
    return playbackInfo(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PlaybackInfoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playbackInfoHash() => r'fbd5a5e8c8d3a74a4236e75786557a1df0ad87e3';

/// 播放信息（riverpod 状态，供播放器页面消费）

final class PlaybackInfoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PlaybackInfo>, (String, int)> {
  PlaybackInfoFamily._()
    : super(
        retry: null,
        name: r'playbackInfoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 播放信息（riverpod 状态，供播放器页面消费）

  PlaybackInfoProvider call(String id, int ep) =>
      PlaybackInfoProvider._(argument: (id, ep), from: this);

  @override
  String toString() => r'playbackInfoProvider';
}

/// 详情页「相关推荐」首屏（12 条）

@ProviderFor(relatedVideos)
final relatedVideosProvider = RelatedVideosFamily._();

/// 详情页「相关推荐」首屏（12 条）

final class RelatedVideosProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoCard>>,
          List<VideoCard>,
          FutureOr<List<VideoCard>>
        >
    with $FutureModifier<List<VideoCard>>, $FutureProvider<List<VideoCard>> {
  /// 详情页「相关推荐」首屏（12 条）
  RelatedVideosProvider._({
    required RelatedVideosFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'relatedVideosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$relatedVideosHash();

  @override
  String toString() {
    return r'relatedVideosProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VideoCard>> create(Ref ref) {
    final argument = this.argument as String;
    return relatedVideos(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RelatedVideosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$relatedVideosHash() => r'b0f1e43dd11f9f5665caf5dd5ee3d6ea6d05bcdf';

/// 详情页「相关推荐」首屏（12 条）

final class RelatedVideosFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VideoCard>>, String> {
  RelatedVideosFamily._()
    : super(
        retry: null,
        name: r'relatedVideosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 详情页「相关推荐」首屏（12 条）

  RelatedVideosProvider call(String id) =>
      RelatedVideosProvider._(argument: id, from: this);

  @override
  String toString() => r'relatedVideosProvider';
}

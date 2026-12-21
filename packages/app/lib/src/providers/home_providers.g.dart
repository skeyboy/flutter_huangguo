// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 首页聚合数据

@ProviderFor(homeData)
final homeDataProvider = HomeDataProvider._();

/// 首页聚合数据

final class HomeDataProvider
    extends
        $FunctionalProvider<AsyncValue<HomeData>, HomeData, FutureOr<HomeData>>
    with $FutureModifier<HomeData>, $FutureProvider<HomeData> {
  /// 首页聚合数据
  HomeDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDataProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDataHash();

  @$internal
  @override
  $FutureProviderElement<HomeData> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<HomeData> create(Ref ref) {
    return homeData(ref);
  }
}

String _$homeDataHash() => r'6c85c1ec18ea6c00930008895d6c018dbac5ae29';

/// 最近更新（分页）

@ProviderFor(latestList)
final latestListProvider = LatestListFamily._();

/// 最近更新（分页）

final class LatestListProvider
    extends
        $FunctionalProvider<
          AsyncValue<Paged<VideoCard>>,
          Paged<VideoCard>,
          FutureOr<Paged<VideoCard>>
        >
    with $FutureModifier<Paged<VideoCard>>, $FutureProvider<Paged<VideoCard>> {
  /// 最近更新（分页）
  LatestListProvider._({
    required LatestListFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'latestListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$latestListHash();

  @override
  String toString() {
    return r'latestListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Paged<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Paged<VideoCard>> create(Ref ref) {
    final argument = this.argument as int;
    return latestList(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LatestListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$latestListHash() => r'1f6c1868ee5758ddd66768be2aa96d0d1cd0473f';

/// 最近更新（分页）

final class LatestListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Paged<VideoCard>>, int> {
  LatestListFamily._()
    : super(
        retry: null,
        name: r'latestListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 最近更新（分页）

  LatestListProvider call(int page) =>
      LatestListProvider._(argument: page, from: this);

  @override
  String toString() => r'latestListProvider';
}

/// 精选推荐（分页）

@ProviderFor(recommendList)
final recommendListProvider = RecommendListFamily._();

/// 精选推荐（分页）

final class RecommendListProvider
    extends
        $FunctionalProvider<
          AsyncValue<Paged<VideoCard>>,
          Paged<VideoCard>,
          FutureOr<Paged<VideoCard>>
        >
    with $FutureModifier<Paged<VideoCard>>, $FutureProvider<Paged<VideoCard>> {
  /// 精选推荐（分页）
  RecommendListProvider._({
    required RecommendListFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'recommendListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recommendListHash();

  @override
  String toString() {
    return r'recommendListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Paged<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Paged<VideoCard>> create(Ref ref) {
    final argument = this.argument as int;
    return recommendList(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecommendListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recommendListHash() => r'51b3e62bdc96c30c22ae3ff6a39d3c23b419d776';

/// 精选推荐（分页）

final class RecommendListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Paged<VideoCard>>, int> {
  RecommendListFamily._()
    : super(
        retry: null,
        name: r'recommendListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 精选推荐（分页）

  RecommendListProvider call(int page) =>
      RecommendListProvider._(argument: page, from: this);

  @override
  String toString() => r'recommendListProvider';
}

/// 按分类 id 分页（首页分类推荐区块的更多页）

@ProviderFor(cateVideoList)
final cateVideoListProvider = CateVideoListFamily._();

/// 按分类 id 分页（首页分类推荐区块的更多页）

final class CateVideoListProvider
    extends
        $FunctionalProvider<
          AsyncValue<Paged<VideoCard>>,
          Paged<VideoCard>,
          FutureOr<Paged<VideoCard>>
        >
    with $FutureModifier<Paged<VideoCard>>, $FutureProvider<Paged<VideoCard>> {
  /// 按分类 id 分页（首页分类推荐区块的更多页）
  CateVideoListProvider._({
    required CateVideoListFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'cateVideoListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cateVideoListHash();

  @override
  String toString() {
    return r'cateVideoListProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Paged<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Paged<VideoCard>> create(Ref ref) {
    final argument = this.argument as (String, int);
    return cateVideoList(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is CateVideoListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cateVideoListHash() => r'05ba87d7f7f13b69991ad1fac5d4e6d0716d0a2c';

/// 按分类 id 分页（首页分类推荐区块的更多页）

final class CateVideoListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Paged<VideoCard>>, (String, int)> {
  CateVideoListFamily._()
    : super(
        retry: null,
        name: r'cateVideoListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 按分类 id 分页（首页分类推荐区块的更多页）

  CateVideoListProvider call(String cateId, int page) =>
      CateVideoListProvider._(argument: (cateId, page), from: this);

  @override
  String toString() => r'cateVideoListProvider';
}

/// 分类枚举

@ProviderFor(categories)
final categoriesProvider = CategoriesProvider._();

/// 分类枚举

final class CategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CategoryItem>>,
          List<CategoryItem>,
          FutureOr<List<CategoryItem>>
        >
    with
        $FutureModifier<List<CategoryItem>>,
        $FutureProvider<List<CategoryItem>> {
  /// 分类枚举
  CategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<CategoryItem>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CategoryItem>> create(Ref ref) {
    return categories(ref);
  }
}

String _$categoriesHash() => r'960e91e0d5737c6859b97ba0b0becfcf28bfb0b9';

/// 榜单

@ProviderFor(rankList)
final rankListProvider = RankListFamily._();

/// 榜单

final class RankListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RankItem>>,
          List<RankItem>,
          FutureOr<List<RankItem>>
        >
    with $FutureModifier<List<RankItem>>, $FutureProvider<List<RankItem>> {
  /// 榜单
  RankListProvider._({
    required RankListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'rankListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rankListHash();

  @override
  String toString() {
    return r'rankListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RankItem>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RankItem>> create(Ref ref) {
    final argument = this.argument as String;
    return rankList(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RankListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rankListHash() => r'74b3e7228a652ef1267a515b0b05bc6b3a53ce19';

/// 榜单

final class RankListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<RankItem>>, String> {
  RankListFamily._()
    : super(
        retry: null,
        name: r'rankListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 榜单

  RankListProvider call(String type) =>
      RankListProvider._(argument: type, from: this);

  @override
  String toString() => r'rankListProvider';
}

/// 专题列表

@ProviderFor(topicList)
final topicListProvider = TopicListProvider._();

/// 专题列表

final class TopicListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TopicItem>>,
          List<TopicItem>,
          FutureOr<List<TopicItem>>
        >
    with $FutureModifier<List<TopicItem>>, $FutureProvider<List<TopicItem>> {
  /// 专题列表
  TopicListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'topicListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$topicListHash();

  @$internal
  @override
  $FutureProviderElement<List<TopicItem>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<TopicItem>> create(Ref ref) {
    return topicList(ref);
  }
}

String _$topicListHash() => r'752c4154ca5392d9efff99c998e96b69b91ebcf6';

/// 分类视频（分页）

@ProviderFor(categoryList)
final categoryListProvider = CategoryListFamily._();

/// 分类视频（分页）

final class CategoryListProvider
    extends
        $FunctionalProvider<
          AsyncValue<Paged<VideoCard>>,
          Paged<VideoCard>,
          FutureOr<Paged<VideoCard>>
        >
    with $FutureModifier<Paged<VideoCard>>, $FutureProvider<Paged<VideoCard>> {
  /// 分类视频（分页）
  CategoryListProvider._({
    required CategoryListFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'categoryListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$categoryListHash();

  @override
  String toString() {
    return r'categoryListProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Paged<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Paged<VideoCard>> create(Ref ref) {
    final argument = this.argument as (String, int);
    return categoryList(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is CategoryListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$categoryListHash() => r'9961e61eab1ce25aa1372ce4890760556cf3b910';

/// 分类视频（分页）

final class CategoryListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Paged<VideoCard>>, (String, int)> {
  CategoryListFamily._()
    : super(
        retry: null,
        name: r'categoryListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 分类视频（分页）

  CategoryListProvider call(String route, int page) =>
      CategoryListProvider._(argument: (route, page), from: this);

  @override
  String toString() => r'categoryListProvider';
}

/// 搜索（分页）

@ProviderFor(searchResult)
final searchResultProvider = SearchResultFamily._();

/// 搜索（分页）

final class SearchResultProvider
    extends
        $FunctionalProvider<
          AsyncValue<Paged<VideoCard>>,
          Paged<VideoCard>,
          FutureOr<Paged<VideoCard>>
        >
    with $FutureModifier<Paged<VideoCard>>, $FutureProvider<Paged<VideoCard>> {
  /// 搜索（分页）
  SearchResultProvider._({
    required SearchResultFamily super.from,
    required (String, int) super.argument,
  }) : super(
         retry: null,
         name: r'searchResultProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchResultHash();

  @override
  String toString() {
    return r'searchResultProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Paged<VideoCard>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Paged<VideoCard>> create(Ref ref) {
    final argument = this.argument as (String, int);
    return searchResult(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is SearchResultProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchResultHash() => r'ba95103771c443a77f628664e4c5b2c06202a59f';

/// 搜索（分页）

final class SearchResultFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Paged<VideoCard>>, (String, int)> {
  SearchResultFamily._()
    : super(
        retry: null,
        name: r'searchResultProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 搜索（分页）

  SearchResultProvider call(String keyword, int page) =>
      SearchResultProvider._(argument: (keyword, page), from: this);

  @override
  String toString() => r'searchResultProvider';
}

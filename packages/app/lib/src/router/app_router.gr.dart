// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [AboutPage]
class AboutRoute extends PageRouteInfo<void> {
  const AboutRoute({List<PageRouteInfo>? children})
    : super(AboutRoute.name, initialChildren: children);

  static const String name = 'AboutRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AboutPage();
    },
  );
}

/// generated route for
/// [AuthorPage]
class AuthorRoute extends PageRouteInfo<AuthorRouteArgs> {
  AuthorRoute({Key? key, required String id, List<PageRouteInfo>? children})
    : super(
        AuthorRoute.name,
        args: AuthorRouteArgs(key: key, id: id),
        rawPathParams: {'id': id},
        initialChildren: children,
      );

  static const String name = 'AuthorRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<AuthorRouteArgs>(
        orElse: () => AuthorRouteArgs(id: pathParams.getString('id')),
      );
      return AuthorPage(key: args.key, id: args.id);
    },
  );
}

class AuthorRouteArgs {
  const AuthorRouteArgs({this.key, required this.id});

  final Key? key;

  final String id;

  @override
  String toString() {
    return 'AuthorRouteArgs{key: $key, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AuthorRouteArgs) return false;
    return key == other.key && id == other.id;
  }

  @override
  int get hashCode => key.hashCode ^ id.hashCode;
}

/// generated route for
/// [DetailPage]
class DetailRoute extends PageRouteInfo<DetailRouteArgs> {
  DetailRoute({Key? key, required String id, List<PageRouteInfo>? children})
    : super(
        DetailRoute.name,
        args: DetailRouteArgs(key: key, id: id),
        rawPathParams: {'id': id},
        initialChildren: children,
      );

  static const String name = 'DetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<DetailRouteArgs>(
        orElse: () => DetailRouteArgs(id: pathParams.getString('id')),
      );
      return DetailPage(key: args.key, id: args.id);
    },
  );
}

class DetailRouteArgs {
  const DetailRouteArgs({this.key, required this.id});

  final Key? key;

  final String id;

  @override
  String toString() {
    return 'DetailRouteArgs{key: $key, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DetailRouteArgs) return false;
    return key == other.key && id == other.id;
  }

  @override
  int get hashCode => key.hashCode ^ id.hashCode;
}

/// generated route for
/// [DiscoverCategoriesPage]
class DiscoverCategoriesRoute extends PageRouteInfo<void> {
  const DiscoverCategoriesRoute({List<PageRouteInfo>? children})
    : super(DiscoverCategoriesRoute.name, initialChildren: children);

  static const String name = 'DiscoverCategoriesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DiscoverCategoriesPage();
    },
  );
}

/// generated route for
/// [DiscoverPage]
class DiscoverRoute extends PageRouteInfo<void> {
  const DiscoverRoute({List<PageRouteInfo>? children})
    : super(DiscoverRoute.name, initialChildren: children);

  static const String name = 'DiscoverRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DiscoverPage();
    },
  );
}

/// generated route for
/// [DiscoverPostsPage]
class DiscoverPostsRoute extends PageRouteInfo<void> {
  const DiscoverPostsRoute({List<PageRouteInfo>? children})
    : super(DiscoverPostsRoute.name, initialChildren: children);

  static const String name = 'DiscoverPostsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DiscoverPostsPage();
    },
  );
}

/// generated route for
/// [DiscoverRanksPage]
class DiscoverRanksRoute extends PageRouteInfo<void> {
  const DiscoverRanksRoute({List<PageRouteInfo>? children})
    : super(DiscoverRanksRoute.name, initialChildren: children);

  static const String name = 'DiscoverRanksRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DiscoverRanksPage();
    },
  );
}

/// generated route for
/// [DiscoverTopicsPage]
class DiscoverTopicsRoute extends PageRouteInfo<void> {
  const DiscoverTopicsRoute({List<PageRouteInfo>? children})
    : super(DiscoverTopicsRoute.name, initialChildren: children);

  static const String name = 'DiscoverTopicsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DiscoverTopicsPage();
    },
  );
}

/// generated route for
/// [DramaPage]
class DramaRoute extends PageRouteInfo<void> {
  const DramaRoute({List<PageRouteInfo>? children})
    : super(DramaRoute.name, initialChildren: children);

  static const String name = 'DramaRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DramaPage();
    },
  );
}

/// generated route for
/// [FeedPage]
class FeedRoute extends PageRouteInfo<void> {
  const FeedRoute({List<PageRouteInfo>? children})
    : super(FeedRoute.name, initialChildren: children);

  static const String name = 'FeedRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const FeedPage();
    },
  );
}

/// generated route for
/// [FeedTodayPage]
class FeedTodayRoute extends PageRouteInfo<void> {
  const FeedTodayRoute({List<PageRouteInfo>? children})
    : super(FeedTodayRoute.name, initialChildren: children);

  static const String name = 'FeedTodayRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const FeedTodayPage();
    },
  );
}

/// generated route for
/// [HomePage]
class HomeRoute extends PageRouteInfo<void> {
  const HomeRoute({List<PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const HomePage();
    },
  );
}

/// generated route for
/// [LoginPage]
class LoginRoute extends PageRouteInfo<void> {
  const LoginRoute({List<PageRouteInfo>? children})
    : super(LoginRoute.name, initialChildren: children);

  static const String name = 'LoginRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LoginPage();
    },
  );
}

/// generated route for
/// [LongVideosPage]
class LongVideosRoute extends PageRouteInfo<void> {
  const LongVideosRoute({List<PageRouteInfo>? children})
    : super(LongVideosRoute.name, initialChildren: children);

  static const String name = 'LongVideosRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LongVideosPage();
    },
  );
}

/// generated route for
/// [MainShellPage]
class MainShellRoute extends PageRouteInfo<void> {
  const MainShellRoute({List<PageRouteInfo>? children})
    : super(MainShellRoute.name, initialChildren: children);

  static const String name = 'MainShellRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MainShellPage();
    },
  );
}

/// generated route for
/// [MessagesPage]
class MessagesRoute extends PageRouteInfo<void> {
  const MessagesRoute({List<PageRouteInfo>? children})
    : super(MessagesRoute.name, initialChildren: children);

  static const String name = 'MessagesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MessagesPage();
    },
  );
}

/// generated route for
/// [MinePage]
class MineRoute extends PageRouteInfo<void> {
  const MineRoute({List<PageRouteInfo>? children})
    : super(MineRoute.name, initialChildren: children);

  static const String name = 'MineRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MinePage();
    },
  );
}

/// generated route for
/// [MyListPage]
class MyListRoute extends PageRouteInfo<MyListRouteArgs> {
  MyListRoute({Key? key, required String type, List<PageRouteInfo>? children})
    : super(
        MyListRoute.name,
        args: MyListRouteArgs(key: key, type: type),
        rawPathParams: {'type': type},
        initialChildren: children,
      );

  static const String name = 'MyListRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<MyListRouteArgs>(
        orElse: () => MyListRouteArgs(type: pathParams.getString('type')),
      );
      return MyListPage(key: args.key, type: args.type);
    },
  );
}

class MyListRouteArgs {
  const MyListRouteArgs({this.key, required this.type});

  final Key? key;

  final String type;

  @override
  String toString() {
    return 'MyListRouteArgs{key: $key, type: $type}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MyListRouteArgs) return false;
    return key == other.key && type == other.type;
  }

  @override
  int get hashCode => key.hashCode ^ type.hashCode;
}

/// generated route for
/// [PlayerPage]
class PlayerRoute extends PageRouteInfo<PlayerRouteArgs> {
  PlayerRoute({
    Key? key,
    required String id,
    required int ep,
    bool? autoNext,
    List<PageRouteInfo>? children,
  }) : super(
         PlayerRoute.name,
         args: PlayerRouteArgs(key: key, id: id, ep: ep, autoNext: autoNext),
         rawPathParams: {'id': id, 'ep': ep},
         rawQueryParams: {'autoNext': autoNext},
         initialChildren: children,
       );

  static const String name = 'PlayerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<PlayerRouteArgs>(
        orElse: () => PlayerRouteArgs(
          id: pathParams.getString('id'),
          ep: pathParams.getInt('ep'),
          autoNext: queryParams.optBool('autoNext'),
        ),
      );
      return PlayerPage(
        key: args.key,
        id: args.id,
        ep: args.ep,
        autoNext: args.autoNext,
      );
    },
  );
}

class PlayerRouteArgs {
  const PlayerRouteArgs({
    this.key,
    required this.id,
    required this.ep,
    this.autoNext,
  });

  final Key? key;

  final String id;

  final int ep;

  final bool? autoNext;

  @override
  String toString() {
    return 'PlayerRouteArgs{key: $key, id: $id, ep: $ep, autoNext: $autoNext}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PlayerRouteArgs) return false;
    return key == other.key &&
        id == other.id &&
        ep == other.ep &&
        autoNext == other.autoNext;
  }

  @override
  int get hashCode =>
      key.hashCode ^ id.hashCode ^ ep.hashCode ^ autoNext.hashCode;
}

/// generated route for
/// [PostDetailPage]
class PostDetailRoute extends PageRouteInfo<PostDetailRouteArgs> {
  PostDetailRoute({Key? key, required String id, List<PageRouteInfo>? children})
    : super(
        PostDetailRoute.name,
        args: PostDetailRouteArgs(key: key, id: id),
        rawPathParams: {'id': id},
        initialChildren: children,
      );

  static const String name = 'PostDetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<PostDetailRouteArgs>(
        orElse: () => PostDetailRouteArgs(id: pathParams.getString('id')),
      );
      return PostDetailPage(key: args.key, id: args.id);
    },
  );
}

class PostDetailRouteArgs {
  const PostDetailRouteArgs({this.key, required this.id});

  final Key? key;

  final String id;

  @override
  String toString() {
    return 'PostDetailRouteArgs{key: $key, id: $id}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PostDetailRouteArgs) return false;
    return key == other.key && id == other.id;
  }

  @override
  int get hashCode => key.hashCode ^ id.hashCode;
}

/// generated route for
/// [PostsPage]
class PostsRoute extends PageRouteInfo<void> {
  const PostsRoute({List<PageRouteInfo>? children})
    : super(PostsRoute.name, initialChildren: children);

  static const String name = 'PostsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const PostsPage();
    },
  );
}

/// generated route for
/// [ProfileEditPage]
class ProfileEditRoute extends PageRouteInfo<void> {
  const ProfileEditRoute({List<PageRouteInfo>? children})
    : super(ProfileEditRoute.name, initialChildren: children);

  static const String name = 'ProfileEditRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ProfileEditPage();
    },
  );
}

/// generated route for
/// [RankPage]
class RankRoute extends PageRouteInfo<void> {
  const RankRoute({List<PageRouteInfo>? children})
    : super(RankRoute.name, initialChildren: children);

  static const String name = 'RankRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const RankPage();
    },
  );
}

/// generated route for
/// [SearchPage]
class SearchRoute extends PageRouteInfo<void> {
  const SearchRoute({List<PageRouteInfo>? children})
    : super(SearchRoute.name, initialChildren: children);

  static const String name = 'SearchRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SearchPage();
    },
  );
}

/// generated route for
/// [SectionMorePage]
class SectionMoreRoute extends PageRouteInfo<SectionMoreRouteArgs> {
  SectionMoreRoute({
    Key? key,
    required String type,
    required String id,
    String? title,
    List<PageRouteInfo>? children,
  }) : super(
         SectionMoreRoute.name,
         args: SectionMoreRouteArgs(key: key, type: type, id: id, title: title),
         rawPathParams: {'type': type, 'id': id},
         rawQueryParams: {'title': title},
         initialChildren: children,
       );

  static const String name = 'SectionMoreRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<SectionMoreRouteArgs>(
        orElse: () => SectionMoreRouteArgs(
          type: pathParams.getString('type'),
          id: pathParams.getString('id'),
          title: queryParams.optString('title'),
        ),
      );
      return SectionMorePage(
        key: args.key,
        type: args.type,
        id: args.id,
        title: args.title,
      );
    },
  );
}

class SectionMoreRouteArgs {
  const SectionMoreRouteArgs({
    this.key,
    required this.type,
    required this.id,
    this.title,
  });

  final Key? key;

  final String type;

  final String id;

  final String? title;

  @override
  String toString() {
    return 'SectionMoreRouteArgs{key: $key, type: $type, id: $id, title: $title}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SectionMoreRouteArgs) return false;
    return key == other.key &&
        type == other.type &&
        id == other.id &&
        title == other.title;
  }

  @override
  int get hashCode =>
      key.hashCode ^ type.hashCode ^ id.hashCode ^ title.hashCode;
}

/// generated route for
/// [SortVideosPage]
class SortVideosRoute extends PageRouteInfo<void> {
  const SortVideosRoute({List<PageRouteInfo>? children})
    : super(SortVideosRoute.name, initialChildren: children);

  static const String name = 'SortVideosRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SortVideosPage();
    },
  );
}

/// generated route for
/// [SwipePage]
class SwipeRoute extends PageRouteInfo<void> {
  const SwipeRoute({List<PageRouteInfo>? children})
    : super(SwipeRoute.name, initialChildren: children);

  static const String name = 'SwipeRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SwipePage();
    },
  );
}

/// generated route for
/// [TagVideosPage]
class TagVideosRoute extends PageRouteInfo<TagVideosRouteArgs> {
  TagVideosRoute({Key? key, required String tag, List<PageRouteInfo>? children})
    : super(
        TagVideosRoute.name,
        args: TagVideosRouteArgs(key: key, tag: tag),
        rawPathParams: {'tag': tag},
        initialChildren: children,
      );

  static const String name = 'TagVideosRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<TagVideosRouteArgs>(
        orElse: () => TagVideosRouteArgs(tag: pathParams.getString('tag')),
      );
      return TagVideosPage(key: args.key, tag: args.tag);
    },
  );
}

class TagVideosRouteArgs {
  const TagVideosRouteArgs({this.key, required this.tag});

  final Key? key;

  final String tag;

  @override
  String toString() {
    return 'TagVideosRouteArgs{key: $key, tag: $tag}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TagVideosRouteArgs) return false;
    return key == other.key && tag == other.tag;
  }

  @override
  int get hashCode => key.hashCode ^ tag.hashCode;
}

/// generated route for
/// [TopicDetailPage]
class TopicDetailRoute extends PageRouteInfo<TopicDetailRouteArgs> {
  TopicDetailRoute({
    Key? key,
    required String slug,
    List<PageRouteInfo>? children,
  }) : super(
         TopicDetailRoute.name,
         args: TopicDetailRouteArgs(key: key, slug: slug),
         rawPathParams: {'slug': slug},
         initialChildren: children,
       );

  static const String name = 'TopicDetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<TopicDetailRouteArgs>(
        orElse: () => TopicDetailRouteArgs(slug: pathParams.getString('slug')),
      );
      return TopicDetailPage(key: args.key, slug: args.slug);
    },
  );
}

class TopicDetailRouteArgs {
  const TopicDetailRouteArgs({this.key, required this.slug});

  final Key? key;

  final String slug;

  @override
  String toString() {
    return 'TopicDetailRouteArgs{key: $key, slug: $slug}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TopicDetailRouteArgs) return false;
    return key == other.key && slug == other.slug;
  }

  @override
  int get hashCode => key.hashCode ^ slug.hashCode;
}

/// generated route for
/// [TopicPage]
class TopicRoute extends PageRouteInfo<void> {
  const TopicRoute({List<PageRouteInfo>? children})
    : super(TopicRoute.name, initialChildren: children);

  static const String name = 'TopicRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const TopicPage();
    },
  );
}

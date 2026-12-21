import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../features/detail/detail_page.dart';
import '../features/messages/messages_page.dart';
import '../features/player/player_page.dart';
import '../features/posts/post_detail_page.dart';
import '../features/posts/posts_page.dart';
import '../features/rank/rank_page.dart';
import '../features/search/search_page.dart';
import '../features/section/section_more_page.dart';
import '../features/shell/main_shell_page.dart';
import '../features/tag/tag_videos_page.dart';
import '../features/topic/topic_detail_page.dart';
import '../features/topic/topic_page.dart';

part 'app_router.gr.dart';

/// 应用路由（auto_route 11）
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
        AutoRoute(path: '/', page: MainShellRoute.page, initial: true),
        AutoRoute(path: '/search', page: SearchRoute.page),
        AutoRoute(path: '/tag/:tag', page: TagVideosRoute.page),
        AutoRoute(path: '/detail/:id', page: DetailRoute.page),
        AutoRoute(path: '/play/:id/:ep', page: PlayerRoute.page),
        AutoRoute(path: '/more/:type/:id', page: SectionMoreRoute.page),
        AutoRoute(path: '/rank', page: RankRoute.page),
        AutoRoute(path: '/topic', page: TopicRoute.page),
        AutoRoute(path: '/topic/:slug', page: TopicDetailRoute.page),
        AutoRoute(path: '/posts', page: PostsRoute.page),
        AutoRoute(path: '/posts/:id', page: PostDetailRoute.page),
        AutoRoute(path: '/messages', page: MessagesRoute.page),
      ];
}

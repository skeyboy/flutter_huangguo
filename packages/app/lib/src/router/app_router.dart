import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../features/author/author_page.dart';
import '../features/detail/detail_page.dart';
import '../features/discover/discover_page.dart';
import '../features/discover/feed_today_page.dart';
import '../features/discover/long_videos_page.dart';
import '../features/discover/sort_videos_page.dart';
import '../features/drama/drama_page.dart';
import '../features/home/home_page.dart';
import '../features/messages/messages_page.dart';
import '../features/mine/about_page.dart';
import '../features/mine/feed_page.dart';
import '../features/mine/login_page.dart';
import '../features/mine/mine_page.dart';
import '../features/mine/profile_edit_page.dart';
import '../features/mine/settings_page.dart';
import '../features/player/player_page.dart';
import '../features/posts/post_detail_page.dart';
import '../features/posts/posts_page.dart';
import '../features/rank/rank_page.dart';
import '../features/search/search_page.dart';
import '../features/section/section_more_page.dart';
import '../features/shell/main_shell_page.dart';
import '../features/swipe/swipe_page.dart';
import '../features/tag/tag_videos_page.dart';
import '../features/topic/topic_detail_page.dart';
import '../features/topic/topic_page.dart';
import 'auth_guard.dart';

part 'app_router.gr.dart';

/// 应用路由（auto_route 11）
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  AppRouter({required AuthGuard authGuard}) : _authGuard = authGuard;

  final AuthGuard _authGuard;

  /// 供刷短剧页监听上层全屏路由（播放器 / 详情）的 pop 时机。
  /// `didPopNext` 早于 `await push()` 完成，也早于 PlayerPage.dispose 的 pause，
  /// SwipePage 据此重新同步系统 UI 并延迟恢复播放。
  static final RouteObserver<ModalRoute<dynamic>> routeObserver =
      RouteObserver<ModalRoute<dynamic>>();

  @override
  RouterConfig<UrlState> config({
    DeepLinkTransformer? deepLinkTransformer,
    DeepLinkBuilder? deepLinkBuilder,
    String? navRestorationScopeId,
    WidgetBuilder? placeholder,
    NavigatorObserversBuilder navigatorObservers =
        AutoRouterDelegate.defaultNavigatorObserversBuilder,
    bool includePrefixMatches = !kIsWeb,
    bool Function(String? location)? neglectWhen,
    bool rebuildStackOnDeepLink = false,
    Listenable? reevaluateListenable,
    Clip clipBehavior = Clip.hardEdge,
  }) {
    return super.config(
      deepLinkTransformer: deepLinkTransformer,
      deepLinkBuilder: deepLinkBuilder,
      navRestorationScopeId: navRestorationScopeId,
      placeholder: placeholder,
      navigatorObservers: () => [
        ...navigatorObservers(),
        routeObserver,
      ],
      includePrefixMatches: includePrefixMatches,
      neglectWhen: neglectWhen,
      rebuildStackOnDeepLink: rebuildStackOnDeepLink,
      reevaluateListenable: reevaluateListenable,
      clipBehavior: clipBehavior,
    );
  }

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: MainShellRoute.page,
      initial: true,
      children: [
        AutoRoute(path: 'home', page: HomeRoute.page, initial: true),
        AutoRoute(
          path: 'discover',
          page: DiscoverRoute.page,
          children: [
            AutoRoute(
              path: 'categories',
              page: DiscoverCategoriesRoute.page,
              initial: true,
            ),
            AutoRoute(path: 'ranks', page: DiscoverRanksRoute.page),
            AutoRoute(path: 'topics', page: DiscoverTopicsRoute.page),
            AutoRoute(path: 'posts', page: DiscoverPostsRoute.page),
          ],
        ),
        AutoRoute(path: 'swipe', page: SwipeRoute.page),
        AutoRoute(path: 'mine', page: MineRoute.page),
      ],
    ),
    // 短剧列表不再作为主壳 Tab，保留顶层路由能力
    AutoRoute(path: '/drama', page: DramaRoute.page),
    AutoRoute(path: '/search', page: SearchRoute.page),
    AutoRoute(path: '/tag/:tag', page: TagVideosRoute.page),
    AutoRoute(path: '/detail/:id', page: DetailRoute.page),
    AutoRoute(path: '/author/:id', page: AuthorRoute.page),
    AutoRoute(
      path: '/sort-videos',
      page: SortVideosRoute.page,
      children: [
        AutoRoute(
          path: ':sort',
          page: SortVideosListRoute.page,
          usesPathAsKey: true,
        ),
      ],
    ),
    AutoRoute(path: '/long-videos', page: LongVideosRoute.page),
    AutoRoute(path: '/feed-today', page: FeedTodayRoute.page),
    AutoRoute(path: '/play/:id/:ep', page: PlayerRoute.page),
    AutoRoute(path: '/more/:type/:id', page: SectionMoreRoute.page),
    AutoRoute(path: '/rank', page: RankRoute.page),
    AutoRoute(path: '/topic', page: TopicRoute.page),
    AutoRoute(path: '/topic/:slug', page: TopicDetailRoute.page),
    AutoRoute(path: '/posts', page: PostsRoute.page),
    AutoRoute(path: '/posts/:id', page: PostDetailRoute.page),
    AutoRoute(
      path: '/messages',
      page: MessagesRoute.page,
      guards: [_authGuard],
    ),
    AutoRoute(path: '/login', page: LoginRoute.page),
    AutoRoute(
      path: '/profile-edit',
      page: ProfileEditRoute.page,
      guards: [_authGuard],
    ),
    AutoRoute(path: '/settings', page: SettingsRoute.page),
    AutoRoute(path: '/about', page: AboutRoute.page),
    AutoRoute(path: '/feed', page: FeedRoute.page, guards: [_authGuard]),
  ];
}

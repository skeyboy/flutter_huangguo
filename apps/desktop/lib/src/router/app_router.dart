import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart' show Key, RouterConfig;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../features/author/author_page.dart';
import '../features/browse/browse_list_page.dart';
import '../features/browse/browse_page.dart';
import '../features/browse/section_more_page.dart';
import '../features/browse/topics_page.dart';
import '../features/detail/video_detail_page.dart';
import '../features/library/library_page.dart';
import '../features/player/player_controller.dart';
import '../features/player/player_interaction_rail.dart';
import '../features/player/player_page.dart';
import '../features/rank/rank_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import '../features/tag/tag_videos_page.dart';
import '../features/topic/topic_detail_page.dart';
import '../shell/desktop_shell_page.dart';

part 'app_router.gr.dart';

final desktopRouterProvider = Provider<AppRouter>((ref) => AppRouter());

final desktopRouterConfigProvider = Provider<RouterConfig<UrlState>>(
  (ref) => ref.watch(desktopRouterProvider).config(),
);

/// 桌面端路由（auto_route 11）
///
/// 结构：
/// - 左侧 Sidebar：[DesktopShellRoute] 下的 4 个一级 Tab（浏览 / 搜索 / 片库 / 设置）
/// - 右侧顶部 Tab：[BrowseRoute] 下的 4 个内容 Tab（推荐 / 最近上新 / 热播榜 / 专题）
/// - 右侧详情区：[DesktopShellRoute] 的详情与次级页面路由（作品 / 专题 / 分区更多 /
///   榜单 / 标签 / 作者），由 AutoRouter.declarative 依据选中状态渲染，
///   支持任意一级 Tab 共享详情列与页面内返回栈
/// - 播放页 [PlayerRoute] 挂在根路由栈，从详情页经 [StackRouter.root] push 后
///   覆盖整个工作区，避免与 declarative 托管的 Shell 栈冲突
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: DesktopShellRoute.page,
      initial: true,
      children: [
        AutoRoute(
          path: 'browse',
          page: BrowseRoute.page,
          initial: true,
          children: [
            AutoRoute(
              path: 'recommend',
              page: BrowseRecommendRoute.page,
              initial: true,
            ),
            AutoRoute(path: 'latest', page: BrowseLatestRoute.page),
            AutoRoute(path: 'hot', page: BrowseHotRoute.page),
            AutoRoute(path: 'topics', page: BrowseTopicsRoute.page),
          ],
        ),
        AutoRoute(path: 'search', page: SearchRoute.page),
        AutoRoute(path: 'library', page: LibraryRoute.page),
        AutoRoute(path: 'settings', page: SettingsRoute.page),
        AutoRoute(path: 'detail/:id', page: VideoDetailRoute.page),
        AutoRoute(path: 'topic/:slug', page: TopicDetailRoute.page),
        AutoRoute(path: 'more/:type/:id', page: SectionMoreRoute.page),
        AutoRoute(path: 'rank', page: RankRoute.page),
        AutoRoute(path: 'tag/:tag', page: TagVideosRoute.page),
        AutoRoute(path: 'author/:id', page: AuthorRoute.page),
      ],
    ),
    // 播放页走根路由栈：declarative 托管的 Shell 子栈不能调用 StackRouter.push
    AutoRoute(path: '/play/:id/:ep', page: PlayerRoute.page),
  ];
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_desktop/src/router/app_router.dart';

void main() {
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

  test('desktop route tree uses sidebar tabs + top tabs + declarative detail', () {
    final router = AppRouter();
    final routes = router.routes;

    expect(routes, hasLength(2));
    expect(routes.last.name, 'PlayerRoute');
    expect(routes.last.path, '/play/:id/:ep');
    final shell = routes.first;
    expect(shell.name, 'DesktopShellRoute');
    expect(shell.initial, isTrue);

    final sidebarNames = shell.children!.map((e) => e.name).toList();
    expect(
      sidebarNames.take(4),
      [
        'BrowseRoute',
        'SearchRoute',
        'LibraryRoute',
        'SettingsRoute',
      ],
    );
    expect(
      sidebarNames.skip(4),
      [
        'VideoDetailRoute',
        'TopicDetailRoute',
        'SectionMoreRoute',
        'RankRoute',
        'TagVideosRoute',
        'AuthorRoute',
      ],
    );

    final browse = shell.children!.first;
    expect(
      browse.children!.map((e) => e.name),
      [
        'BrowseRecommendRoute',
        'BrowseLatestRoute',
        'BrowseHotRoute',
        'BrowseTopicsRoute',
      ],
    );
    expect(browse.children!.first.initial, isTrue);
  });

  test('router config can be created', () {
    final router = AppRouter();
    expect(router.config(), isNotNull);
  });

  test('player route lives on root stack, outside declarative shell collection',
      () {
    final router = AppRouter();
    expect(router.managedByWidget, isFalse);
    expect(router.routeCollection.containsKey('PlayerRoute'), isTrue);
    expect(router.routeCollection.containsKey('DesktopShellRoute'), isTrue);
  });
}

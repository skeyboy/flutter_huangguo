import 'package:flutter_test/flutter_test.dart';
import 'package:hg_desktop/src/router/app_router.dart';

void main() {
  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

  test('desktop route tree uses sidebar tabs + top tabs + declarative detail', () {
    final router = AppRouter();
    final routes = router.routes;

    expect(routes, hasLength(1));
    final shell = routes.single;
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
      ['VideoDetailRoute', 'TopicDetailRoute', 'PlayerRoute'],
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
}

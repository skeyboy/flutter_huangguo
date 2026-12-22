import 'package:auto_route/auto_route.dart';
import 'package:hg_core/hg_core.dart';

/// Ensures protected routes have a persisted login session.
class AuthGuard extends AutoRouteGuard {
  const AuthGuard(this._store);

  final TokenStore _store;

  @override
  Future<void> onNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    final token = await _store.getToken();
    if (token != null && token.isNotEmpty) {
      resolver.next();
      return;
    }

    resolver.redirectUntil(
      PageRouteInfo.named(
        'LoginRoute',
        fragment: resolver.route.stringMatch,
      ),
    );
  }
}

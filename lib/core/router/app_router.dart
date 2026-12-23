import 'package:aqdy/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the widget around a shell route's child: the app shell.
typedef AppShellBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
  Widget child,
);

/// Builds the screen for a path no feature claims.
typedef AppUnknownRouteBuilder = Widget Function(
  BuildContext context,
  GoRouterState state,
);

/// The app's single [GoRouter], assembled from one route list per feature.
///
/// Core never imports a feature. Each feature exposes its own
/// `List<RouteBase>`, and the composition root (`app.dart`) passes the lists
/// here:
///
/// - [standaloneRoutes]: full-screen routes outside the shell, such as login
///   and sign up.
/// - [shellRoutes]: routes that render inside [shellBuilder], such as chat,
///   notifications, reminders and settings.
///
/// Until the chat feature supplies a route for [AppRoutes.chat], the shell
/// shows [placeholderBuilder].
///
/// [redirect] runs before every navigation (for example, signed-out users to
/// login) and again whenever [refreshListenable] notifies.
class AppRouter {
  AppRouter({
    required AppShellBuilder shellBuilder,
    List<RouteBase> standaloneRoutes = const [],
    List<RouteBase> shellRoutes = const [],
    AppUnknownRouteBuilder? unknownRouteBuilder,
    WidgetBuilder? placeholderBuilder,
    String initialLocation = AppRoutes.chat,
    GoRouterRedirect? redirect,
    Listenable? refreshListenable,
  }) : router = _buildRouter(
         shellBuilder: shellBuilder,
         standaloneRoutes: standaloneRoutes,
         shellRoutes: shellRoutes,
         unknownRouteBuilder: unknownRouteBuilder,
         placeholderBuilder: placeholderBuilder,
         initialLocation: initialLocation,
         redirect: redirect,
         refreshListenable: refreshListenable,
       );

  /// Pass to `MaterialApp.router(routerConfig: ...)`.
  final GoRouter router;

  void dispose() => router.dispose();

  static GoRouter _buildRouter({
    required AppShellBuilder shellBuilder,
    required List<RouteBase> standaloneRoutes,
    required List<RouteBase> shellRoutes,
    required AppUnknownRouteBuilder? unknownRouteBuilder,
    required WidgetBuilder? placeholderBuilder,
    required String initialLocation,
    required GoRouterRedirect? redirect,
    required Listenable? refreshListenable,
  }) {
    return GoRouter(
      initialLocation: initialLocation,
      redirect: redirect,
      refreshListenable: refreshListenable,
      routes: [
        ShellRoute(
          builder: shellBuilder,
          routes: [
            ...shellRoutes,
            if (!_declares(shellRoutes, AppRoutes.chat))
              GoRoute(
                path: AppRoutes.chat,
                builder: (context, state) =>
                    placeholderBuilder?.call(context) ??
                    const SizedBox.shrink(),
              ),
          ],
        ),
        ...standaloneRoutes,
      ],
      errorBuilder: unknownRouteBuilder == null
          ? null
          : (context, state) => unknownRouteBuilder(context, state),
    );
  }

  /// Whether [routes] already claims [path] at the top level.
  static bool _declares(List<RouteBase> routes, String path) {
    for (final route in routes) {
      if (route is GoRoute && route.path == path) return true;
    }
    return false;
  }
}

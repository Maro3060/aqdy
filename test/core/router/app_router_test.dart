import 'package:aqdy/core/router/app_router.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// The shell used by every test: a marker plus the matched child.
  Widget shellBuilder(BuildContext context, GoRouterState state, Widget child) {
    return Scaffold(
      body: Column(
        children: [
          const Text('shell'),
          Expanded(child: child),
        ],
      ),
    );
  }

  AppRouter buildRouter({
    List<RouteBase> standaloneRoutes = const [],
    List<RouteBase> shellRoutes = const [],
    WidgetBuilder? placeholderBuilder,
    AppUnknownRouteBuilder? unknownRouteBuilder,
    String initialLocation = AppRoutes.chat,
    GoRouterRedirect? redirect,
    Listenable? refreshListenable,
  }) {
    return AppRouter(
      shellBuilder: shellBuilder,
      redirect: redirect,
      refreshListenable: refreshListenable,
      standaloneRoutes: standaloneRoutes,
      shellRoutes: shellRoutes,
      placeholderBuilder: placeholderBuilder,
      unknownRouteBuilder: unknownRouteBuilder,
      initialLocation: initialLocation,
    );
  }

  Future<void> pumpRouter(WidgetTester tester, AppRouter appRouter) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: appRouter.router));
    await tester.pumpAndSettle();
  }

  group('AppRoutes', () {
    test('paths are absolute and unique', () {
      const paths = [
        AppRoutes.chat,
        AppRoutes.chatWithId,
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.completeProfile,
        AppRoutes.notifications,
        AppRoutes.reminders,
        AppRoutes.settings,
        AppRoutes.subscription,
      ];

      for (final path in paths) {
        expect(path.startsWith('/'), isTrue, reason: path);
      }
      expect(paths.toSet().length, paths.length);
    });

    test('chatFor encodes ids that contain URL syntax', () {
      expect(AppRoutes.chatFor('42'), '/chat/42');
      expect(AppRoutes.chatFor('a b/c'), '/chat/a%20b%2Fc');
    });
  });

  group('AppRouter', () {
    testWidgets('starts on the placeholder when no feature claims the root', (
      tester,
    ) async {
      final appRouter = buildRouter(
        placeholderBuilder: (context) => const Text('placeholder'),
      );

      await pumpRouter(tester, appRouter);

      expect(find.text('shell'), findsOneWidget);
      expect(find.text('placeholder'), findsOneWidget);
    });

    testWidgets('a feature root route replaces the placeholder', (
      tester,
    ) async {
      final appRouter = buildRouter(
        shellRoutes: [
          GoRoute(
            path: AppRoutes.chat,
            builder: (context, state) => const Text('chat home'),
          ),
        ],
        placeholderBuilder: (context) => const Text('placeholder'),
      );

      await pumpRouter(tester, appRouter);

      expect(find.text('chat home'), findsOneWidget);
      expect(find.text('placeholder'), findsNothing);
    });

    testWidgets('composes standalone and shell route lists', (tester) async {
      final appRouter = buildRouter(
        standaloneRoutes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (context, state) => const Text('login screen'),
          ),
        ],
        shellRoutes: [
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const Text('settings screen'),
          ),
        ],
      );

      await pumpRouter(tester, appRouter);

      appRouter.router.go(AppRoutes.login);
      await tester.pumpAndSettle();
      expect(find.text('login screen'), findsOneWidget);
      expect(find.text('shell'), findsNothing);

      appRouter.router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      expect(find.text('settings screen'), findsOneWidget);
      expect(find.text('shell'), findsOneWidget);
    });

    testWidgets('a chat deep link passes its id to the feature', (
      tester,
    ) async {
      final appRouter = buildRouter(
        shellRoutes: [
          GoRoute(
            path: AppRoutes.chatWithId,
            builder: (context, state) =>
                Text('chat ${state.pathParameters['id']}'),
          ),
        ],
      );

      await pumpRouter(tester, appRouter);

      appRouter.router.go(AppRoutes.chatFor('42'));
      await tester.pumpAndSettle();

      expect(find.text('chat 42'), findsOneWidget);
    });

    testWidgets('an unknown path uses the given error screen', (tester) async {
      final appRouter = buildRouter(
        unknownRouteBuilder: (context, state) => Text('missing ${state.uri}'),
      );

      await pumpRouter(tester, appRouter);

      appRouter.router.go('/nope');
      await tester.pumpAndSettle();

      expect(find.text('missing /nope'), findsOneWidget);
    });

    testWidgets('applies the redirect and runs it again on refresh', (
      tester,
    ) async {
      final signedIn = ValueNotifier(false);
      addTearDown(signedIn.dispose);
      final appRouter = buildRouter(
        standaloneRoutes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (context, state) => const Text('login'),
          ),
        ],
        placeholderBuilder: (context) => const Text('home'),
        refreshListenable: signedIn,
        redirect: (context, state) =>
            signedIn.value || state.matchedLocation == AppRoutes.login
            ? null
            : AppRoutes.login,
      );

      await pumpRouter(tester, appRouter);
      expect(find.text('login'), findsOneWidget);

      signedIn.value = true;
      appRouter.router.go(AppRoutes.chat);
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);

      signedIn.value = false;
      await tester.pumpAndSettle();
      expect(find.text('login'), findsOneWidget);
    });
  });
}

import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/shared/widgets/app_drawer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a MaterialApp with a Scaffold containing [AppDrawer]. Each test uses
/// a fresh [GlobalKey<NavigatorState>] so the navigation stack is never shared
/// between tests. (No [GlobalKey<ScaffoldState>] is used: opening a drawer on a
/// keyed Scaffold can trigger a benign Flutter "duplicate global key" warning
/// in tests.)
Widget buildDrawerApp({
  required GlobalKey<NavigatorState> navigatorKey,
  required VoidCallback onNewChat,
  required VoidCallback onNotifications,
  required VoidCallback onRemindMe,
  required VoidCallback onSettings,
}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    locale: const Locale('en'),
    localizationsDelegates: [
      ...featureL10nDelegates,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: const [Locale('en'), Locale('ar')],
    home: Scaffold(
      drawer: AppDrawer(
        onNewChat: onNewChat,
        onNotifications: onNotifications,
        onRemindMe: onRemindMe,
        onSettings: onSettings,
      ),
      body: const Text('home'),
    ),
    routes: {
      '/notifications': (_) => const Text('notifications'),
      '/reminders': (_) => const Text('reminders'),
      '/settings': (_) => const Text('settings'),
    },
  );
}

void main() {
  group('AppDrawer navigation', () {
    Future<void> openDrawer(WidgetTester tester) async {
      // Open the drawer with a drag from the leading edge (EN/LTR).
      final gesture = await tester.startGesture(const Offset(10, 300));
      await gesture.moveTo(const Offset(200, 300));
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    void expectOnRoute(WidgetTester tester, String text) {
      expect(find.text(text), findsOneWidget);
      // Drawer must be closed after navigation completes.
      expect(find.byType(Drawer), findsNothing);
    }

    testWidgets('tap New chat closes drawer and navigates to /', (
      tester,
    ) async {
      final nk = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        buildDrawerApp(
          navigatorKey: nk,
          onNewChat: () => nk.currentState!.pushNamed('/'),
          onNotifications: () => nk.currentState!.pushNamed('/notifications'),
          onRemindMe: () => nk.currentState!.pushNamed('/reminders'),
          onSettings: () => nk.currentState!.pushNamed('/settings'),
        ),
      );

      await openDrawer(tester);
      await tester.tap(find.text('New chat'));
      await tester.pumpAndSettle();

      expectOnRoute(tester, 'home');
    });

    testWidgets(
      'tap Notifications closes drawer and navigates to /notifications',
      (tester) async {
        final nk = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          buildDrawerApp(
            navigatorKey: nk,
            onNewChat: () => nk.currentState!.pushNamed('/'),
            onNotifications: () => nk.currentState!.pushNamed('/notifications'),
            onRemindMe: () => nk.currentState!.pushNamed('/reminders'),
            onSettings: () => nk.currentState!.pushNamed('/settings'),
          ),
        );

        await openDrawer(tester);
        await tester.tap(find.text('Notifications'));
        await tester.pumpAndSettle();

        expectOnRoute(tester, 'notifications');
      },
    );

    testWidgets('tap Remind me closes drawer and navigates to /reminders', (
      tester,
    ) async {
      final nk = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        buildDrawerApp(
          navigatorKey: nk,
          onNewChat: () => nk.currentState!.pushNamed('/'),
          onNotifications: () => nk.currentState!.pushNamed('/notifications'),
          onRemindMe: () => nk.currentState!.pushNamed('/reminders'),
          onSettings: () => nk.currentState!.pushNamed('/settings'),
        ),
      );

      await openDrawer(tester);
      await tester.tap(find.text('Remind me'));
      await tester.pumpAndSettle();

      expectOnRoute(tester, 'reminders');
    });

    testWidgets('tap Settings closes drawer and navigates to /settings', (
      tester,
    ) async {
      final nk = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        buildDrawerApp(
          navigatorKey: nk,
          onNewChat: () => nk.currentState!.pushNamed('/'),
          onNotifications: () => nk.currentState!.pushNamed('/notifications'),
          onRemindMe: () => nk.currentState!.pushNamed('/reminders'),
          onSettings: () => nk.currentState!.pushNamed('/settings'),
        ),
      );

      await openDrawer(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expectOnRoute(tester, 'settings');
    });

    testWidgets('repeated taps navigate reliably every time', (tester) async {
      final nk = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        buildDrawerApp(
          navigatorKey: nk,
          onNewChat: () => nk.currentState!.pushNamed('/'),
          onNotifications: () => nk.currentState!.pushNamed('/notifications'),
          onRemindMe: () => nk.currentState!.pushNamed('/reminders'),
          onSettings: () => nk.currentState!.pushNamed('/settings'),
        ),
      );

      for (var i = 0; i < 5; i++) {
        await openDrawer(tester);
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('settings'), findsOneWidget);
        await nk.currentState!.maybePop();
        await tester.pumpAndSettle();

        await openDrawer(tester);
        await tester.tap(find.text('Remind me'));
        await tester.pumpAndSettle();
        expect(find.text('reminders'), findsOneWidget);
        await nk.currentState!.maybePop();
        await tester.pumpAndSettle();
      }
    });
  });
}

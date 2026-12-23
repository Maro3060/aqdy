import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_error_card.dart';
import 'package:aqdy/features/history/presentation/widgets/history_drawer.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/features/reminders/presentation/pages/reminders_page.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/helpers/fakes.dart';
import '../helpers/fake_feature_dependencies.dart';
import '../helpers/memory_preferences_store.dart';

class _Harness {
  final prefs = MemoryPreferencesStore();
  late final LocaleCubit localeCubit = LocaleCubit(prefs);
  late final FakeAuthRepository auth = FakeAuthRepository()
    ..currentUser = testUser;
  late final AuthSession authSession = AuthSession(auth);

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    registerFakeFeatureDependencies(getIt);
    await tester.pumpWidget(
      App(localeCubit: localeCubit, authSession: authSession),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    authSession.dispose();
    localeCubit.close();
  }
}

Finder _drawerText(String label) =>
    find.descendant(of: find.byType(Drawer), matching: find.text(label));

void main() {
  tearDown(() => getIt.reset());

  testWidgets(
    'signed-in app opens chat, history, notifications and reminders',
    (tester) async {
      final harness = _Harness();
      addTearDown(harness.dispose);
      await harness.pump(tester);

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(ChatPage), findsOneWidget);
      expect(find.text('Hello.'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(find.byType(HistoryDrawerSection), findsOneWidget);
      expect(find.text('Commercial Lease Agreement'), findsOneWidget);
      expect(_drawerText('Notifications'), findsOneWidget);
      expect(_drawerText('Remind me'), findsOneWidget);

      await tester.tap(_drawerText('Notifications'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(_drawerText('Remind me'));
      await tester.pumpAndSettle();
      expect(find.byType(RemindersPage), findsOneWidget);

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(_drawerText('New chat'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatPage), findsOneWidget);
      expect(find.text('Hello.'), findsOneWidget);
    },
  );

  testWidgets('New chat on the home screen starts a fresh chat every time', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    Finder composer() => find.descendant(
      of: find.byType(ChatPage),
      matching: find.byType(TextField),
    );
    String composerText() =>
        tester.widget<TextField>(composer()).controller!.text;

    for (var i = 0; i < 2; i++) {
      await tester.enterText(composer(), 'draft question');
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(_drawerText('New chat'));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
      expect(composerText(), isEmpty);
    }

    // A router refresh (e.g. the auth session notifying) keeps the chat.
    await tester.enterText(composer(), 'draft question');
    GoRouter.of(tester.element(find.byType(AppShell))).refresh();
    await tester.pumpAndSettle();
    expect(composerText(), 'draft question');
  });

  testWidgets('history item opens its chat route instead of an unknown route', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Commercial Lease Agreement'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(ChatErrorCard), findsOneWidget);
    expect(find.text('This chat no longer exists'), findsOneWidget);
    expect(find.text('This page does not exist.'), findsNothing);
  });

  testWidgets('an unknown chat id stays on the chat screen', (tester) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go('/chat/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(ChatErrorCard), findsOneWidget);
    expect(find.text('This page does not exist.'), findsNothing);
  });
}

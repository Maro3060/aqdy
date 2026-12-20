import 'dart:async';

import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_feature_dependencies.dart';
import '../../helpers/memory_preferences_store.dart';
import '../auth/helpers/fakes.dart';

void main() {
  tearDown(() => getIt.reset());

  testWidgets('a push tap opens the chat from its chat_id', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    registerFakeFeatureDependencies(getIt);

    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    final auth = FakeAuthRepository()..currentUser = testUser;
    final authSession = AuthSession(auth);
    final taps = StreamController<Map<String, String>>.broadcast();
    addTearDown(() {
      authSession.dispose();
      localeCubit.close();
      taps.close();
    });

    await tester.pumpWidget(
      App(
        localeCubit: localeCubit,
        authSession: authSession,
        pushTaps: taps.stream,
      ),
    );
    await tester.pumpAndSettle();

    // Start somewhere other than chat so navigation is observable.
    GoRouter.of(tester.element(find.byType(AppShell))).go('/notifications');
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsPage), findsOneWidget);

    taps.add({'type': 'reminder_due', 'chat_id': 'chat-1'});
    await tester.pumpAndSettle();

    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(NotificationsPage), findsNothing);
  });

  testWidgets('a push tap without chat_id does not navigate', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    registerFakeFeatureDependencies(getIt);

    final localeCubit = LocaleCubit(MemoryPreferencesStore());
    final auth = FakeAuthRepository()..currentUser = testUser;
    final authSession = AuthSession(auth);
    final taps = StreamController<Map<String, String>>.broadcast();
    addTearDown(() {
      authSession.dispose();
      localeCubit.close();
      taps.close();
    });

    await tester.pumpWidget(
      App(
        localeCubit: localeCubit,
        authSession: authSession,
        pushTaps: taps.stream,
      ),
    );
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(AppShell))).go('/notifications');
    await tester.pumpAndSettle();

    taps.add({'type': 'reminder_due'});
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
  });
}

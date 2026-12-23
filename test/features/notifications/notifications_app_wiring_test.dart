import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/notifications/presentation/pages/notifications_page.dart';
import 'package:aqdy/shared/widgets/app_header.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_feature_dependencies.dart';
import '../../helpers/memory_preferences_store.dart';
import '../auth/helpers/fakes.dart';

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

Finder _headerTitle(String text) =>
    find.descendant(of: find.byType(AppHeader), matching: find.text(text));

void main() {
  tearDown(() => getIt.reset());

  testWidgets('notifications route shows the shell header title', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go(AppRoutes.notifications);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
    expect(_headerTitle('Notifications'), findsOneWidget);
  });

  testWidgets('notifications shell title is localized in Arabic', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    GoRouter.of(tester.element(find.byType(AppShell)))
        .go(AppRoutes.notifications);
    await tester.pumpAndSettle();
    await harness.localeCubit.setLocale(const Locale('ar'));
    await tester.pumpAndSettle();

    expect(_headerTitle('الإشعارات'), findsOneWidget);
    expect(_headerTitle('Notifications'), findsNothing);
  });
}

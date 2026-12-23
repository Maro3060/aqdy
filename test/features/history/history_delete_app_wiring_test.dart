import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:aqdy/features/chat/presentation/widgets/chat_error_card.dart';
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

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AppShell)));

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

Future<void> _deleteFromDrawer(WidgetTester tester, String title) async {
  await tester.longPress(find.text(title));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Delete'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets('deleting the open chat navigates to the new chat route', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    final router = _router(tester);
    router.go(AppRoutes.chatFor('chat-1'));
    await tester.pumpAndSettle();
    expect(_path(router), AppRoutes.chatFor('chat-1'));
    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(ChatErrorCard), findsOneWidget);

    await _openDrawer(tester);
    await _deleteFromDrawer(tester, 'Commercial Lease Agreement');

    expect(_path(router), AppRoutes.chat);
    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(ChatErrorCard), findsNothing);
  });

  testWidgets('deleting another chat keeps the open chat route', (
    tester,
  ) async {
    final harness = _Harness();
    addTearDown(harness.dispose);
    await harness.pump(tester);

    final router = _router(tester);
    router.go(AppRoutes.chatFor('chat-1'));
    await tester.pumpAndSettle();
    expect(_path(router), AppRoutes.chatFor('chat-1'));

    await _openDrawer(tester);
    await _deleteFromDrawer(tester, 'Employment Contract');

    expect(_path(router), AppRoutes.chatFor('chat-1'));
    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.byType(ChatErrorCard), findsOneWidget);
    expect(find.text('Employment Contract'), findsNothing);
  });
}

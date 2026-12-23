import 'dart:async';

import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:aqdy/features/reminders/presentation/pages/reminders_page.dart';
import 'package:aqdy/features/reminders/reminders_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fakes.dart';

class _FakePushClient implements PushClient {
  final _foreground = StreamController<PushMessageData>.broadcast();

  @override
  Stream<PushMessageData> get foregroundMessages => _foreground.stream;

  @override
  Stream<bool> get authStates => const Stream.empty();

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<Map<String, String>> get notificationTaps => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<String?> currentToken() async => null;

  @override
  Future<void> showForeground(PushMessageData message) async {}

  @override
  Future<void> signOut() async {}

  void emitReminderDue() {
    _foreground.add(
      const PushMessageData(
        data: {'type': 'reminder_due', 'reminder_id': 'r1'},
      ),
    );
  }

  Future<void> close() => _foreground.close();
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  test('declares the reminders screen inside the app shell', () {
    expect(remindersRoutes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.reminders,
    ]);
  });

  testWidgets('route wires foreground reminder_due pushes into the list', (
    tester,
  ) async {
    final repository = FakeRemindersRepository();
    var refreshed = false;
    repository.onGetReminders = (_, _, _) => Result.success(
      ReminderPage(
        items: [
          sampleReminder(
            id: 'r1',
            name: refreshed ? 'After push' : 'Before push',
          ),
        ],
      ),
    );
    final pushClient = _FakePushClient();
    addTearDown(pushClient.close);
    getIt
      ..registerSingleton<PushClient>(pushClient)
      ..registerFactory<RemindersCubit>(() => RemindersCubit(repository));
    final router = GoRouter(
      initialLocation: AppRoutes.reminders,
      routes: remindersRoutes,
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: LocaleCubit.supportedLocales,
        localizationsDelegates: [
          ...featureL10nDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(const Locale('en')),
        darkTheme: AppTheme.dark(const Locale('en')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RemindersPage), findsOneWidget);
    expect(find.text('Before push'), findsOneWidget);

    refreshed = true;
    pushClient.emitReminderDue();
    await tester.pumpAndSettle();

    expect(repository.listCalls, [
      (ReminderStatus.upcoming, null, null),
      (ReminderStatus.upcoming, null, null),
    ]);
    expect(find.text('After push'), findsOneWidget);
    expect(find.text('Before push'), findsNothing);
  });
}

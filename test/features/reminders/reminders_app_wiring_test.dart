import 'package:aqdy/app.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/reminders/data/reminder_sync.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_feature_dependencies.dart';
import '../../helpers/memory_preferences_store.dart';
import '../auth/helpers/fakes.dart';
import 'helpers/fakes.dart';

void main() {
  tearDown(() => getIt.reset());

  testWidgets('app resyncs reminders at start and on a language change, and '
      'clears them on sign-out', (tester) async {
    final auth = FakeAuthRepository()..currentUser = testUser;
    final session = AuthSession(auth);
    final locale = LocaleCubit(MemoryPreferencesStore());
    addTearDown(session.dispose);
    addTearDown(locale.close);
    final scheduler = FakeReminderScheduler();
    final repository = FakeRemindersRepository()
      ..onGetReminders = (_, _, _) =>
          Result.success(ReminderPage(items: [sampleReminder(id: 'r1')]));
    registerFakeFeatureDependencies(getIt);
    getIt
      ..registerFactory(() => LoginCubit(SignIn(auth, FakeProfileRepository())))
      ..registerFactory(() => PasswordResetCubit(auth));

    await tester.pumpWidget(
      App(
        localeCubit: locale,
        authSession: session,
        reminderSync: ReminderSync(repository, scheduler, isIos: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(scheduler.events, ['cancelAll', 'schedule:r1']);

    scheduler.events.clear();
    await locale.setLocale(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(scheduler.events, ['cancelAll', 'schedule:r1']);

    scheduler.events.clear();
    auth.authStates.add(null);
    await tester.pumpAndSettle();
    expect(scheduler.events, ['cancelAll']);
  });
}

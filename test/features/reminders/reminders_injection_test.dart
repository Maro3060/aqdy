import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/repositories/reminders_repository_impl.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_state.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:aqdy/features/reminders/reminders_injection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

void main() {
  test('registers the fake reminders source and repository', () {
    final getIt = GetIt.asNewInstance();

    registerRemindersDependencies(getIt);

    expect(getIt<RemindersDataSource>(), isA<FakeRemindersDataSource>());
    expect(getIt<RemindersRepository>(), isA<RemindersRepositoryImpl>());
  });

  test('registers fresh list and create/edit form cubits', () async {
    final getIt = GetIt.asNewInstance();
    registerRemindersDependencies(getIt);
    final listCubit = getIt<RemindersCubit>();
    final secondListCubit = getIt<RemindersCubit>();
    final createCubit = getIt<ReminderFormCubit>();
    final editCubit = getIt<ReminderFormCubit>(
      param1: Reminder(
        reminderId: 'r1',
        name: 'Renewal',
        chatId: 'c1',
        chatTitle: 'Rental contract',
        remindAt: DateTime.utc(2027, 1, 1, 9),
        sent: false,
        createdAt: DateTime.utc(2026, 12, 1, 9),
      ),
    );
    addTearDown(() async {
      await listCubit.close();
      await secondListCubit.close();
      await createCubit.close();
      await editCubit.close();
    });

    expect(listCubit, isNot(same(secondListCubit)));
    expect(createCubit.state.mode, ReminderFormMode.create);
    expect(editCubit.state.mode, ReminderFormMode.edit);
    expect(editCubit.state.name, 'Renewal');
  });
}

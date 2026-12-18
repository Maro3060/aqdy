import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/repositories/reminders_repository_impl.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:get_it/get_it.dart';

/// Registers the reminders feature. Called from bootstrap.dart after the core
/// dependencies.
void registerRemindersDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<RemindersDataSource>(FakeRemindersDataSource.new)
    ..registerLazySingleton<RemindersRepository>(
      () => RemindersRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerFactory<RemindersCubit>(() => RemindersCubit(getIt()))
    ..registerFactoryParam<ReminderFormCubit, Reminder?, void>(
      (initial, _) => ReminderFormCubit(getIt(), initial: initial),
    );
}

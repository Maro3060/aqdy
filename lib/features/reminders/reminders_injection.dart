import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/features/reminders/data/datasources/api_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/reminders/data/reminder_sync.dart';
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
    ..registerLazySingleton<RemindersDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiRemindersDataSource(getIt())
          : FakeRemindersDataSource(),
    )
    ..registerLazySingleton<RemindersRepository>(
      () => RemindersRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => FlutterLocalReminderScheduler(
        locale: () => getIt<LocaleCubit>().state,
      ),
    )
    ..registerLazySingleton<ReminderSync>(() => ReminderSync(getIt(), getIt()))
    ..registerFactory<RemindersCubit>(
      () => RemindersCubit(getIt(), getIt(), getIt()),
    )
    ..registerFactoryParam<ReminderFormCubit, Reminder?, void>(
      (initial, _) =>
          ReminderFormCubit(getIt(), scheduler: getIt(), initial: initial),
    );
}

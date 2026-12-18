import 'package:aqdy/features/reminders/data/datasources/fake_reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/data/repositories/reminders_repository_impl.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';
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
}

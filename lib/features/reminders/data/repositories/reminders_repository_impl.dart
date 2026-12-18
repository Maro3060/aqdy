import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';

class RemindersRepositoryImpl implements RemindersRepository {
  const RemindersRepositoryImpl(this._source, this._mapper);

  final RemindersDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<ReminderPage>> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  }) => _guard(
    () => _source.getReminders(status: status, cursor: cursor, limit: limit),
  );

  @override
  Future<Result<Reminder>> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) => _guard(
    () =>
        _source.createReminder(name: name, chatId: chatId, remindAt: remindAt),
  );

  @override
  Future<Result<Reminder>> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  }) => _guard(
    () => _source.updateReminder(reminderId: reminderId, update: update),
  );

  @override
  Future<Result<void>> deleteReminder(String reminderId) =>
      _guard(() => _source.deleteReminder(reminderId));

  @override
  Future<Result<List<ContractSummary>>> getContracts() =>
      _guard(_source.getContracts);

  @override
  Future<Result<List<KeyDate>>> getKeyDates(String chatId) =>
      _guard(() => _source.getKeyDates(chatId));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.success(await call());
    } catch (error) {
      return Result.failure(
        RemindersFailure(remindersErrorOf(_mapper.map(error))),
      );
    }
  }
}

import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/core/error/result.dart';

/// Reminders and the contract data its modal needs.
///
/// The contract list and key dates go through this feature's own data source,
/// never through the history or chat features.
abstract interface class RemindersRepository {
  Future<Result<ReminderPage>> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  });

  Future<Result<Reminder>> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  });

  Future<Result<Reminder>> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  });

  Future<Result<void>> deleteReminder(String reminderId);

  Future<Result<List<ContractSummary>>> getContracts();

  Future<Result<List<KeyDate>>> getKeyDates(String chatId);
}

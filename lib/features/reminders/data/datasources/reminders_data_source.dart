import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';

/// Reminders and the contract data they need. Throws core exceptions
/// (`ServerException`, `NetworkException`, ...).
abstract interface class RemindersDataSource {
  Future<ReminderPage> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  });

  Future<Reminder> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  });

  Future<Reminder> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  });

  Future<void> deleteReminder(String reminderId);

  Future<List<ContractSummary>> getContracts();

  Future<List<KeyDate>> getKeyDates(String chatId);
}

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/domain/repositories/reminders_repository.dart';

const networkRemindersFailure = RemindersFailure(RemindersError.network);

/// Records calls and answers with the handlers or defaults set on it.
class FakeRemindersRepository implements RemindersRepository {
  Result<ReminderPage> Function(
    ReminderStatus status,
    String? cursor,
    int? limit,
  )?
  onGetReminders;

  Result<Reminder> Function(String name, String chatId, DateTime remindAt)?
  onCreateReminder;

  Result<Reminder> Function(String reminderId, ReminderUpdate update)?
  onUpdateReminder;

  Result<void> Function(String reminderId)? onDeleteReminder;

  Result<List<ContractSummary>> Function()? onGetContracts;

  Result<List<KeyDate>> Function(String chatId)? onGetKeyDates;

  final listCalls = <(ReminderStatus, String?, int?)>[];
  final createCalls = <(String, String, DateTime)>[];
  final updateCalls = <(String, ReminderUpdate)>[];
  final deleteCalls = <String>[];
  final keyDateCalls = <String>[];
  int getContractsCalls = 0;

  @override
  Future<Result<ReminderPage>> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  }) async {
    listCalls.add((status, cursor, limit));
    return (onGetReminders ??
        (_, _, _) => const Result.success(ReminderPage(items: [])))(
      status,
      cursor,
      limit,
    );
  }

  @override
  Future<Result<Reminder>> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) async {
    createCalls.add((name, chatId, remindAt));
    return (onCreateReminder ??
        (name, chatId, remindAt) => Result.success(
          Reminder(
            reminderId: 'created-1',
            name: name,
            chatId: chatId,
            chatTitle: null,
            remindAt: remindAt.toUtc(),
            sent: false,
            createdAt: remindAt.toUtc(),
          ),
        ))(name, chatId, remindAt);
  }

  @override
  Future<Result<Reminder>> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  }) async {
    updateCalls.add((reminderId, update));
    return (onUpdateReminder ??
        (reminderId, update) => Result.success(
          Reminder(
            reminderId: reminderId,
            name: update.name ?? 'Reminder',
            chatId: 'c1',
            chatTitle: 'Contract',
            remindAt: update.remindAt ?? DateTime.utc(2027, 1, 1, 9),
            sent: update.remindAt == null,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ))(reminderId, update);
  }

  @override
  Future<Result<void>> deleteReminder(String reminderId) async {
    deleteCalls.add(reminderId);
    return (onDeleteReminder ?? (_) => const Result.success(null))(reminderId);
  }

  @override
  Future<Result<List<ContractSummary>>> getContracts() async {
    getContractsCalls++;
    return (onGetContracts ?? () => const Result.success([]))();
  }

  @override
  Future<Result<List<KeyDate>>> getKeyDates(String chatId) async {
    keyDateCalls.add(chatId);
    return (onGetKeyDates ?? (_) => const Result.success([]))(chatId);
  }
}

/// Records scheduler calls for cubit tests.
class FakeReminderScheduler implements ReminderScheduler {
  final List<Reminder> scheduled = <Reminder>[];
  final List<String> cancelled = <String>[];
  final List<String> events = <String>[];
  int cancelCalls = 0;
  int cancelAllCalls = 0;

  @override
  Future<void> schedule(Reminder reminder) async {
    scheduled.add(reminder);
    events.add('schedule:${reminder.reminderId}');
  }

  @override
  Future<void> cancel(String reminderId) async {
    cancelled.add(reminderId);
    cancelCalls++;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    events.add('cancelAll');
  }
}

Reminder sampleReminder({
  String id = 'r1',
  String name = 'Renewal',
  String chatId = 'c1',
  String? chatTitle = 'Rental contract',
  DateTime? remindAt,
  bool sent = false,
}) => Reminder(
  reminderId: id,
  name: name,
  chatId: chatId,
  chatTitle: chatTitle,
  remindAt: remindAt ?? DateTime.utc(2027, 1, 1, 9),
  sent: sent,
  createdAt: DateTime.utc(2026, 12, 1, 9),
);

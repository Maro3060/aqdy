import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';

/// The API allows reminder names of 1-100 characters.
const maxReminderNameLength = 100;

enum ReminderNameError { empty, tooLong }

enum ReminderContractError { required }

enum ReminderDateTimeError { notFuture }

ReminderNameError? validateReminderName(String value) {
  final name = value.trim();
  if (name.isEmpty) return ReminderNameError.empty;
  if (name.length > maxReminderNameLength) return ReminderNameError.tooLong;
  return null;
}

ReminderContractError? validateReminderContract(String? chatId) =>
    chatId == null || chatId.trim().isEmpty
    ? ReminderContractError.required
    : null;

ReminderDateTimeError? validateReminderDateTime(
  DateTime remindAt,
  DateTime now,
) => remindAt.isAfter(now) ? null : ReminderDateTimeError.notFuture;

/// Builds the smallest PATCH for an edit. Unchanged fields are left out, so a
/// name-only edit of a sent reminder keeps its past `remind_at` and stays past.
ReminderUpdate reminderUpdateFor({
  required Reminder original,
  required String name,
  required DateTime remindAt,
}) {
  final trimmedName = name.trim();
  final nextUtc = remindAt.toUtc();
  final nameChanged = trimmedName != original.name.trim();
  final timeChanged =
      nextUtc.microsecondsSinceEpoch !=
      original.remindAt.toUtc().microsecondsSinceEpoch;

  return ReminderUpdate(
    name: nameChanged ? trimmedName : null,
    remindAt: timeChanged ? nextUtc : null,
  );
}

import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateReminderName', () {
    test('rejects empty and whitespace-only names', () {
      expect(validateReminderName(''), ReminderNameError.empty);
      expect(validateReminderName('   '), ReminderNameError.empty);
    });

    test('accepts 1-100 characters after trimming', () {
      expect(validateReminderName('Renewal'), isNull);
      expect(validateReminderName('  ${'a' * 100}  '), isNull);
    });

    test('rejects names longer than 100 characters', () {
      expect(validateReminderName('a' * 101), ReminderNameError.tooLong);
    });
  });

  group('validateReminderDateTime', () {
    final now = DateTime.utc(2026, 12, 18, 10);

    test('accepts a future moment', () {
      expect(
        validateReminderDateTime(now.add(const Duration(minutes: 1)), now),
        isNull,
      );
    });

    test('rejects now and the past', () {
      expect(
        validateReminderDateTime(now, now),
        ReminderDateTimeError.notFuture,
      );
      expect(
        validateReminderDateTime(now.subtract(const Duration(seconds: 1)), now),
        ReminderDateTimeError.notFuture,
      );
    });
  });

  group('reminderUpdateFor', () {
    final sentPast = Reminder(
      reminderId: 'r1',
      name: 'Old name',
      chatId: 'c1',
      chatTitle: 'Contract',
      remindAt: DateTime.utc(2026, 1, 1, 9),
      sent: true,
      createdAt: DateTime.utc(2025, 12, 1),
    );

    test('is empty when nothing changed', () {
      final update = reminderUpdateFor(
        original: sentPast,
        name: 'Old name',
        remindAt: sentPast.remindAt,
      );

      expect(update.isEmpty, isTrue);
      expect(update.name, isNull);
      expect(update.remindAt, isNull);
    });

    test('name-only edit of a sent reminder does not resend remind_at', () {
      final update = reminderUpdateFor(
        original: sentPast,
        name: '  New name  ',
        remindAt: sentPast.remindAt,
      );

      expect(update.name, 'New name');
      expect(update.remindAt, isNull);
    });

    test('changed date/time is sent as UTC', () {
      final next = DateTime.utc(2027, 2, 3, 12, 30);
      final update = reminderUpdateFor(
        original: sentPast,
        name: 'Old name',
        remindAt: next.toLocal(),
      );

      expect(update.name, isNull);
      expect(update.remindAt, next);
      expect(update.remindAt!.isUtc, isTrue);
    });

    test('both changed fields are sent', () {
      final next = DateTime.utc(2027, 2, 3, 12, 30);
      final update = reminderUpdateFor(
        original: sentPast,
        name: 'New name',
        remindAt: next,
      );

      expect(update.name, 'New name');
      expect(update.remindAt, next);
    });
  });
}

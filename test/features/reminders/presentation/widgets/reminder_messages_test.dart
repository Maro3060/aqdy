import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_ar.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_en.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (name, l10n) in [
    ('en', RemindersL10nEn()),
    ('ar', RemindersL10nAr()),
  ]) {
    group(name, () {
      test('maps every reminders error code to a string', () {
        expect(
          reminderErrorText(l10n, RemindersError.validation),
          l10n.errorValidation,
        );
        expect(
          reminderErrorText(l10n, RemindersError.notFound),
          l10n.errorNotFound,
        );
        expect(
          reminderErrorText(l10n, RemindersError.network),
          l10n.errorNetwork,
        );
        expect(
          reminderErrorText(l10n, RemindersError.generic),
          l10n.errorGeneric,
        );
      });

      test('maps every field error and keeps null when valid', () {
        expect(reminderNameErrorText(l10n, null), isNull);
        expect(
          reminderNameErrorText(l10n, ReminderNameError.empty),
          l10n.errorNameRequired,
        );
        expect(
          reminderNameErrorText(l10n, ReminderNameError.tooLong),
          l10n.errorNameTooLong,
        );
        expect(reminderContractErrorText(l10n, null), isNull);
        expect(
          reminderContractErrorText(l10n, ReminderContractError.required),
          l10n.errorContractRequired,
        );
        expect(reminderDateTimeErrorText(l10n, null), isNull);
        expect(
          reminderDateTimeErrorText(l10n, ReminderDateTimeError.notFuture),
          l10n.errorDateTimeNotFuture,
        );
      });
    });
  }
}

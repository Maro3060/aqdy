import 'package:aqdy/features/reminders/domain/reminder_validation.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n.dart';

/// User-facing text for a reminders request failure.
String reminderErrorText(RemindersL10n l10n, RemindersError error) =>
    switch (error) {
      RemindersError.validation => l10n.errorValidation,
      RemindersError.notFound => l10n.errorNotFound,
      RemindersError.network => l10n.errorNetwork,
      RemindersError.generic => l10n.errorGeneric,
    };

String? reminderNameErrorText(RemindersL10n l10n, ReminderNameError? error) =>
    switch (error) {
      null => null,
      ReminderNameError.empty => l10n.errorNameRequired,
      ReminderNameError.tooLong => l10n.errorNameTooLong,
    };

String? reminderContractErrorText(
  RemindersL10n l10n,
  ReminderContractError? error,
) => switch (error) {
  null => null,
  ReminderContractError.required => l10n.errorContractRequired,
};

String? reminderDateTimeErrorText(
  RemindersL10n l10n,
  ReminderDateTimeError? error,
) => switch (error) {
  null => null,
  ReminderDateTimeError.notFuture => l10n.errorDateTimeNotFuture,
};

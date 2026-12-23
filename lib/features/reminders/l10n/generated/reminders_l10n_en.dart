// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'reminders_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class RemindersL10nEn extends RemindersL10n {
  RemindersL10nEn([String locale = 'en']) : super(locale);

  @override
  String get screenTitle => 'Remind me';

  @override
  String get upcomingTab => 'Upcoming';

  @override
  String get pastTab => 'Past';

  @override
  String get createReminderButton => 'Create reminder';

  @override
  String get statusSent => 'Sent';

  @override
  String get statusDueNow => 'Due now';

  @override
  String statusInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'In 1 day',
    );
    return '$_temp0';
  }

  @override
  String statusInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count hours',
      one: 'In 1 hour',
    );
    return '$_temp0';
  }

  @override
  String statusInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count minutes',
      one: 'In 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get linkedContractLabel => 'Linked contract';

  @override
  String get untitledContract => 'Untitled contract';

  @override
  String get moreOptionsTooltip => 'More options';

  @override
  String get editAction => 'Edit';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deleteDialogTitle => 'Delete reminder?';

  @override
  String get deleteDialogMessage =>
      'This reminder will be deleted. This cannot be undone.';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get newReminderTitle => 'New reminder';

  @override
  String get editReminderTitle => 'Edit reminder';

  @override
  String get closeTooltip => 'Close';

  @override
  String get reminderNameLabel => 'Reminder name';

  @override
  String get reminderNameHint => 'e.g. Renewal deadline';

  @override
  String get selectContractLabel => 'Select contract';

  @override
  String get contractHint => 'Pick a contract';

  @override
  String get contractLoading => 'Loading contracts…';

  @override
  String get contractsLoadError => 'Couldn\'t load contracts';

  @override
  String get retryButton => 'Try again';

  @override
  String get dateLabel => 'Date';

  @override
  String get timeLabel => 'Time';

  @override
  String get saveButton => 'Save';

  @override
  String get errorNameRequired => 'Enter a reminder name';

  @override
  String get errorNameTooLong => 'Use 100 characters or fewer';

  @override
  String get errorContractRequired => 'Choose a contract';

  @override
  String get errorDateTimeNotFuture => 'Choose a date and time in the future';

  @override
  String get errorValidation => 'Check the reminder details and try again';

  @override
  String get errorNotFound => 'The reminder or contract was not found';

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorGeneric => 'Something went wrong. Try again';

  @override
  String get emptyUpcoming => 'No upcoming reminders';

  @override
  String get emptyPast => 'No past reminders';

  @override
  String get loadingLabel => 'Loading reminders';

  @override
  String get notificationTitle => 'Reminder';
}

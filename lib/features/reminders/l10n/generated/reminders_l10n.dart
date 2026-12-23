import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'reminders_l10n_ar.dart';
import 'reminders_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of RemindersL10n
/// returned by `RemindersL10n.of(context)`.
///
/// Applications need to include `RemindersL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/reminders_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: RemindersL10n.localizationsDelegates,
///   supportedLocales: RemindersL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the RemindersL10n.supportedLocales
/// property.
abstract class RemindersL10n {
  RemindersL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static RemindersL10n of(BuildContext context) {
    return Localizations.of<RemindersL10n>(context, RemindersL10n)!;
  }

  static const LocalizationsDelegate<RemindersL10n> delegate =
      _RemindersL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Title of the reminders screen and its drawer item.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get screenTitle;

  /// Tab showing reminders that have not been sent yet.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcomingTab;

  /// Tab showing reminders already sent.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get pastTab;

  /// Floating button on the reminders screen and primary button of the create modal.
  ///
  /// In en, this message translates to:
  /// **'Create reminder'**
  String get createReminderButton;

  /// Status pill on a reminder that has already been sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSent;

  /// Status pill on a reminder whose time has arrived while it waits to be dispatched.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get statusDueNow;

  /// Status pill on an upcoming reminder, counting whole days until it is due.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 day} other{In {count} days}}'**
  String statusInDays(int count);

  /// Status pill on an upcoming reminder with less than a day left, counting whole hours until it is due.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 hour} other{In {count} hours}}'**
  String statusInHours(int count);

  /// Status pill on an upcoming reminder with less than an hour left, counting whole minutes until it is due.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 minute} other{In {count} minutes}}'**
  String statusInMinutes(int count);

  /// Small label above the contract title in a reminder card.
  ///
  /// In en, this message translates to:
  /// **'Linked contract'**
  String get linkedContractLabel;

  /// Fallback contract title when a chat has no analysis title yet.
  ///
  /// In en, this message translates to:
  /// **'Untitled contract'**
  String get untitledContract;

  /// Accessibility label of the reminder card's kebab menu button.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptionsTooltip;

  /// Menu item that opens the reminder in edit mode.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// Menu item and confirmation button that deletes a reminder.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// Title of the confirmation dialog before deleting a reminder.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder?'**
  String get deleteDialogTitle;

  /// Body of the confirmation dialog before deleting a reminder.
  ///
  /// In en, this message translates to:
  /// **'This reminder will be deleted. This cannot be undone.'**
  String get deleteDialogMessage;

  /// Button that cancels the delete dialog or closes the reminder modal.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// Title of the modal when creating a reminder.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get newReminderTitle;

  /// Title of the modal when editing a reminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminderTitle;

  /// Accessibility label of the modal's close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeTooltip;

  /// Label above the reminder name field in the modal.
  ///
  /// In en, this message translates to:
  /// **'Reminder name'**
  String get reminderNameLabel;

  /// Placeholder inside the reminder name field.
  ///
  /// In en, this message translates to:
  /// **'e.g. Renewal deadline'**
  String get reminderNameHint;

  /// Label above the contract selector in the reminder modal.
  ///
  /// In en, this message translates to:
  /// **'Select contract'**
  String get selectContractLabel;

  /// Placeholder shown in the contract dropdown before one is chosen.
  ///
  /// In en, this message translates to:
  /// **'Pick a contract'**
  String get contractHint;

  /// Placeholder while the contract list loads in the reminder modal.
  ///
  /// In en, this message translates to:
  /// **'Loading contracts…'**
  String get contractLoading;

  /// Error shown when the contract list for the reminder modal fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load contracts'**
  String get contractsLoadError;

  /// Button that retries the failed request on the reminders screen or modal.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryButton;

  /// Label above the date picker in the reminder modal.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// Label above the time picker in the reminder modal.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeLabel;

  /// Primary button of the reminder modal when editing.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// Validation error when the reminder name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a reminder name'**
  String get errorNameRequired;

  /// Validation error when the reminder name is longer than 100 characters.
  ///
  /// In en, this message translates to:
  /// **'Use 100 characters or fewer'**
  String get errorNameTooLong;

  /// Validation error when no contract is selected for a new reminder.
  ///
  /// In en, this message translates to:
  /// **'Choose a contract'**
  String get errorContractRequired;

  /// Validation error when the chosen reminder date and time is not in the future.
  ///
  /// In en, this message translates to:
  /// **'Choose a date and time in the future'**
  String get errorDateTimeNotFuture;

  /// Error message when the server rejects the reminder as invalid.
  ///
  /// In en, this message translates to:
  /// **'Check the reminder details and try again'**
  String get errorValidation;

  /// Error message when the reminder or its contract no longer exists.
  ///
  /// In en, this message translates to:
  /// **'The reminder or contract was not found'**
  String get errorNotFound;

  /// Error message when the device is offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errorNetwork;

  /// Generic error message for reminders.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again'**
  String get errorGeneric;

  /// Empty state of the Upcoming tab.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminders'**
  String get emptyUpcoming;

  /// Empty state of the Past tab.
  ///
  /// In en, this message translates to:
  /// **'No past reminders'**
  String get emptyPast;

  /// Accessibility label of the loading spinner on the reminders screen.
  ///
  /// In en, this message translates to:
  /// **'Loading reminders'**
  String get loadingLabel;

  /// Title of a scheduled local reminder notification.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get notificationTitle;
}

class _RemindersL10nDelegate extends LocalizationsDelegate<RemindersL10n> {
  const _RemindersL10nDelegate();

  @override
  Future<RemindersL10n> load(Locale locale) {
    return SynchronousFuture<RemindersL10n>(lookupRemindersL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_RemindersL10nDelegate old) => false;
}

RemindersL10n lookupRemindersL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return RemindersL10nAr();
    case 'en':
      return RemindersL10nEn();
  }

  throw FlutterError(
    'RemindersL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

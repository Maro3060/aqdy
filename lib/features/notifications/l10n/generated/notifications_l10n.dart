import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'notifications_l10n_ar.dart';
import 'notifications_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of NotificationsL10n
/// returned by `NotificationsL10n.of(context)`.
///
/// Applications need to include `NotificationsL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/notifications_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: NotificationsL10n.localizationsDelegates,
///   supportedLocales: NotificationsL10n.supportedLocales,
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
/// be consistent with the languages listed in the NotificationsL10n.supportedLocales
/// property.
abstract class NotificationsL10n {
  NotificationsL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static NotificationsL10n of(BuildContext context) {
    return Localizations.of<NotificationsL10n>(context, NotificationsL10n)!;
  }

  static const LocalizationsDelegate<NotificationsL10n> delegate = _NotificationsL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// Localized title line for analysis_done notifications.
  ///
  /// In en, this message translates to:
  /// **'Analysis ready'**
  String get notificationAnalysisReady;

  /// Localized title line for analysis_failed notifications.
  ///
  /// In en, this message translates to:
  /// **'Analysis failed'**
  String get notificationAnalysisFailed;

  /// Localized title line for reminder_due notifications.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get notificationReminderDue;

  /// Body line for analysis_done notifications with the contract title.
  ///
  /// In en, this message translates to:
  /// **'Your review of \"{title}\" is ready.'**
  String notificationReviewReady(String title);

  /// Body line for analysis_done notifications when the contract title is missing.
  ///
  /// In en, this message translates to:
  /// **'Your review is ready.'**
  String get notificationReviewReadyFallback;

  /// Body line for reminder_due notifications with the reminder name.
  ///
  /// In en, this message translates to:
  /// **'Your reminder \"{title}\" is due.'**
  String notificationReminderDueBody(String title);

  /// Body line for reminder_due notifications when the reminder name is missing.
  ///
  /// In en, this message translates to:
  /// **'Your reminder is due.'**
  String get notificationReminderDueFallback;

  /// Body line for analysis_failed notifications, inviting the user to retry in the chat.
  ///
  /// In en, this message translates to:
  /// **'Open the chat to try again.'**
  String get notificationFailedGeneric;

  /// Notifications screen title and drawer nav item label.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get navNotificationsLabel;

  /// Button above the notifications list that marks every notification as read.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// Notifications filter chip showing every notification type.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// Notifications filter chip showing analysis notifications only.
  ///
  /// In en, this message translates to:
  /// **'Analyses'**
  String get filterAnalyses;

  /// Notifications filter chip showing reminder notifications only.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get filterReminders;

  /// Day group label for notifications created today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get groupToday;

  /// Day group label for notifications created before today.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get groupEarlier;

  /// Notifications empty state when the feed or selected filter has no items.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get emptyNotifications;

  /// Button that retries loading notifications or the next page.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Error message when notifications fail because the device is offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errorNetwork;

  /// Generic error message for notifications actions.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again'**
  String get errorGeneric;
}

class _NotificationsL10nDelegate extends LocalizationsDelegate<NotificationsL10n> {
  const _NotificationsL10nDelegate();

  @override
  Future<NotificationsL10n> load(Locale locale) {
    return SynchronousFuture<NotificationsL10n>(lookupNotificationsL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_NotificationsL10nDelegate old) => false;
}

NotificationsL10n lookupNotificationsL10n(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return NotificationsL10nAr();
    case 'en': return NotificationsL10nEn();
  }

  throw FlutterError(
    'NotificationsL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

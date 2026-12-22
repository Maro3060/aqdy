import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'settings_l10n_ar.dart';
import 'settings_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SettingsL10n
/// returned by `SettingsL10n.of(context)`.
///
/// Applications need to include `SettingsL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/settings_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SettingsL10n.localizationsDelegates,
///   supportedLocales: SettingsL10n.supportedLocales,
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
/// be consistent with the languages listed in the SettingsL10n.supportedLocales
/// property.
abstract class SettingsL10n {
  SettingsL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SettingsL10n of(BuildContext context) {
    return Localizations.of<SettingsL10n>(context, SettingsL10n)!;
  }

  static const LocalizationsDelegate<SettingsL10n> delegate = _SettingsL10nDelegate();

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

  /// Title of the settings screen and its header.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Dismiss action of dialogs and sheets.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Tooltip of the close button on modals.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Button that retries loading the profile after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Error shown when GET /v1/me fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile'**
  String get loadProfileError;

  /// Error shown when a settings request fails offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errorNetwork;

  /// Error shown when Firebase requires a recent login to delete the account.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again before deleting your account'**
  String get errorReauthRequired;

  /// Generic error shown when a settings action fails.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again'**
  String get errorUnknown;

  /// Accessibility label of the switch-account button on the profile card.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get switchAccountTooltip;

  /// Title of the account switcher sheet.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get switchAccountTitle;

  /// Label above the currently signed-in account in the switcher sheet.
  ///
  /// In en, this message translates to:
  /// **'Current account'**
  String get switchAccountCurrent;

  /// Explanation in the account switcher sheet.
  ///
  /// In en, this message translates to:
  /// **'To use another account, sign out first and sign in again.'**
  String get switchAccountBody;

  /// Button that signs out so the user can sign in with another account.
  ///
  /// In en, this message translates to:
  /// **'Sign out and switch'**
  String get switchAccountAction;

  /// Title of the appearance section card.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Theme option that follows the device setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// Light theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Dark theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Title of the language section card.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// Language option for English, written in English in both locales.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Language option for Arabic, written in Arabic in both locales.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// Title of the plan section card.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planTitle;

  /// Name of the Standard subscription plan.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get planStandard;

  /// Name of the Pro subscription plan.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planPro;

  /// Status pill on the current plan card.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get planActive;

  /// Label of the monthly scans usage bar.
  ///
  /// In en, this message translates to:
  /// **'Scans'**
  String get usageScans;

  /// Label of the monthly PDF exports usage bar.
  ///
  /// In en, this message translates to:
  /// **'Exports'**
  String get usageExports;

  /// Shown instead of a limit when the plan has no monthly cap.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get usageUnlimited;

  /// Usage count shown at the end of a usage bar.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit}'**
  String usageRatio(int used, int limit);

  /// Button on the plan card that opens the subscription screen.
  ///
  /// In en, this message translates to:
  /// **'Manage plan'**
  String get managePlan;

  /// Title of the payment methods section card.
  ///
  /// In en, this message translates to:
  /// **'Payment Methods'**
  String get billingTitle;

  /// Row that opens the payment method modal.
  ///
  /// In en, this message translates to:
  /// **'Add payment method'**
  String get addPaymentMethod;

  /// Title of the payment method modal.
  ///
  /// In en, this message translates to:
  /// **'Add payment method'**
  String get paymentModalTitle;

  /// Wallet button for PayPal in the payment modal.
  ///
  /// In en, this message translates to:
  /// **'PayPal'**
  String get paymentPayPal;

  /// Wallet button for Google Pay in the payment modal.
  ///
  /// In en, this message translates to:
  /// **'Google Pay'**
  String get paymentGooglePay;

  /// Divider text between the wallet buttons and the card form.
  ///
  /// In en, this message translates to:
  /// **'Or pay with card'**
  String get paymentOrPayWithCard;

  /// Label above the cardholder name field.
  ///
  /// In en, this message translates to:
  /// **'Cardholder name'**
  String get paymentCardholderLabel;

  /// Placeholder inside the cardholder name field.
  ///
  /// In en, this message translates to:
  /// **'Name on card'**
  String get paymentCardholderHint;

  /// Label above the card number field.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get paymentCardNumberLabel;

  /// Placeholder inside the card number field.
  ///
  /// In en, this message translates to:
  /// **'1234 5678 9012 3456'**
  String get paymentCardNumberHint;

  /// Label above the card expiry field.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get paymentExpiryLabel;

  /// Placeholder inside the expiry field.
  ///
  /// In en, this message translates to:
  /// **'MM/YY'**
  String get paymentExpiryHint;

  /// Label above the card CVV field.
  ///
  /// In en, this message translates to:
  /// **'CVV'**
  String get paymentCvvLabel;

  /// Placeholder inside the CVV field.
  ///
  /// In en, this message translates to:
  /// **'123'**
  String get paymentCvvHint;

  /// Primary button of the payment method modal.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get paymentSave;

  /// Destructive button that starts account deletion.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// Title of the delete-account confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get deleteAccountTitle;

  /// Warning inside the delete-account confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your chats, analyses, reminders and account. This cannot be undone.'**
  String get deleteAccountBody;

  /// Confirmation button that deletes the account.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAccountConfirm;

  /// Button that signs out of the app.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// App version shown in the settings footer.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0'**
  String get versionLabel;
}

class _SettingsL10nDelegate extends LocalizationsDelegate<SettingsL10n> {
  const _SettingsL10nDelegate();

  @override
  Future<SettingsL10n> load(Locale locale) {
    return SynchronousFuture<SettingsL10n>(lookupSettingsL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SettingsL10nDelegate old) => false;
}

SettingsL10n lookupSettingsL10n(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return SettingsL10nAr();
    case 'en': return SettingsL10nEn();
  }

  throw FlutterError(
    'SettingsL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

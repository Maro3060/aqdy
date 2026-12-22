// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'settings_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SettingsL10nEn extends SettingsL10n {
  SettingsL10nEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Try again';

  @override
  String get loadProfileError => 'Could not load your profile';

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorReauthRequired => 'Please sign in again before deleting your account';

  @override
  String get errorUnknown => 'Something went wrong. Try again';

  @override
  String get switchAccountTooltip => 'Switch account';

  @override
  String get switchAccountTitle => 'Switch account';

  @override
  String get switchAccountCurrent => 'Current account';

  @override
  String get switchAccountBody => 'To use another account, sign out first and sign in again.';

  @override
  String get switchAccountAction => 'Sign out and switch';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get planTitle => 'Plan';

  @override
  String get planStandard => 'Standard';

  @override
  String get planPro => 'Pro';

  @override
  String get planActive => 'Active';

  @override
  String get usageScans => 'Scans';

  @override
  String get usageExports => 'Exports';

  @override
  String get usageUnlimited => 'Unlimited';

  @override
  String usageRatio(int used, int limit) {
    return '$used / $limit';
  }

  @override
  String get managePlan => 'Manage plan';

  @override
  String get billingTitle => 'Payment Methods';

  @override
  String get addPaymentMethod => 'Add payment method';

  @override
  String get paymentModalTitle => 'Add payment method';

  @override
  String get paymentPayPal => 'PayPal';

  @override
  String get paymentGooglePay => 'Google Pay';

  @override
  String get paymentOrPayWithCard => 'Or pay with card';

  @override
  String get paymentCardholderLabel => 'Cardholder name';

  @override
  String get paymentCardholderHint => 'Name on card';

  @override
  String get paymentCardNumberLabel => 'Card number';

  @override
  String get paymentCardNumberHint => '1234 5678 9012 3456';

  @override
  String get paymentExpiryLabel => 'Expiry';

  @override
  String get paymentExpiryHint => 'MM/YY';

  @override
  String get paymentCvvLabel => 'CVV';

  @override
  String get paymentCvvHint => '123';

  @override
  String get paymentSave => 'Save';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete account?';

  @override
  String get deleteAccountBody => 'This permanently deletes your chats, analyses, reminders and account. This cannot be undone.';

  @override
  String get deleteAccountConfirm => 'Delete';

  @override
  String get signOut => 'Sign out';

  @override
  String get versionLabel => 'Version 1.0.0';
}

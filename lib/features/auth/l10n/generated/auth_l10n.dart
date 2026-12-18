import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'auth_l10n_ar.dart';
import 'auth_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AuthL10n
/// returned by `AuthL10n.of(context)`.
///
/// Applications need to include `AuthL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/auth_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AuthL10n.localizationsDelegates,
///   supportedLocales: AuthL10n.supportedLocales,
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
/// be consistent with the languages listed in the AuthL10n.supportedLocales
/// property.
abstract class AuthL10n {
  AuthL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AuthL10n of(BuildContext context) {
    return Localizations.of<AuthL10n>(context, AuthL10n)!;
  }

  static const LocalizationsDelegate<AuthL10n> delegate = _AuthL10nDelegate();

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

  /// Heading of the login screen.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginTitle;

  /// Line under the login heading.
  ///
  /// In en, this message translates to:
  /// **'Sign in to review your contracts'**
  String get loginSubtitle;

  /// Label above the email field.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Label above the password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Tooltip of the button that reveals the password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Tooltip of the button that hides the password.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Primary button of the login screen.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginButton;

  /// Google sign-in button on the login screen.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// Divider text between the email form and the Google button.
  ///
  /// In en, this message translates to:
  /// **'OR CONTINUE WITH'**
  String get orDivider;

  /// Text before the link to the sign-up screen.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountPrompt;

  /// Link from the login screen to the sign-up screen.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get goToSignUp;

  /// Heading of the sign-up screen.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUpTitle;

  /// Line under the sign-up heading.
  ///
  /// In en, this message translates to:
  /// **'Check contracts before you sign them'**
  String get signUpSubtitle;

  /// Label above the full name field.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// Label above the gender selector.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get genderLabel;

  /// Gender option: male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// Gender option: female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// Label above the age field.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// Primary button of the sign-up screen.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountButton;

  /// Google sign-up button on the sign-up screen.
  ///
  /// In en, this message translates to:
  /// **'Sign up with Google'**
  String get signUpWithGoogle;

  /// Text before the link to the login screen.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccountPrompt;

  /// Link from the sign-up screen to the login screen.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get goToLogin;

  /// Heading of the screen that asks for missing profile details after Google sign-in.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get completeProfileTitle;

  /// Line under the complete-profile heading.
  ///
  /// In en, this message translates to:
  /// **'A few details before you start'**
  String get completeProfileSubtitle;

  /// Primary button of the complete-profile screen.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get completeProfileButton;

  /// Validation message for an empty required field.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get errorRequired;

  /// Validation message for a malformed email.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get errorInvalidEmail;

  /// Validation message for a password shorter than 6 characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get errorPasswordTooShort;

  /// Validation message when no gender is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose your gender'**
  String get errorGenderRequired;

  /// Validation message for an age that is not a whole number from 13 to 120.
  ///
  /// In en, this message translates to:
  /// **'Enter an age between 13 and 120'**
  String get errorAgeRange;

  /// Error when Firebase rejects the email or password.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get errorInvalidCredentials;

  /// Error when signing up with an email that has an account.
  ///
  /// In en, this message translates to:
  /// **'An account already uses this email'**
  String get errorEmailInUse;

  /// Error when Firebase rejects the password as weak.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password'**
  String get errorWeakPassword;

  /// Error when the device is offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errorNetwork;

  /// Error when Firebase blocks sign-in after many attempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later'**
  String get errorTooManyRequests;

  /// Generic error message.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again'**
  String get errorUnknown;

  /// Error when the Firebase account exists but saving the profile failed; pressing the button again retries only the profile.
  ///
  /// In en, this message translates to:
  /// **'Your account was created, but your details were not saved. Try again'**
  String get errorProfileNotSaved;

  /// Link under the password field that opens the password reset sheet.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// Heading of the password reset sheet.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetPasswordTitle;

  /// Text under the password reset heading.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a link to choose a new password.'**
  String get resetPasswordBody;

  /// Button of the password reset sheet.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// Confirmation after a reset request; the same whether or not the email has an account.
  ///
  /// In en, this message translates to:
  /// **'If an account uses this email, we sent it a link to reset the password'**
  String get resetLinkSent;

  /// Placeholder inside the email field.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// Placeholder inside the login password field.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get passwordHint;

  /// Placeholder inside the sign-up password field.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get newPasswordHint;

  /// Placeholder inside the full name field.
  ///
  /// In en, this message translates to:
  /// **'Your full name'**
  String get fullNameHint;

  /// Placeholder inside the age field.
  ///
  /// In en, this message translates to:
  /// **'e.g. 30'**
  String get ageHint;

  /// Brand line under the app name on the auth screens; Arabic in both languages, as in docs/ui-design.md "Login" item 2.
  ///
  /// In en, this message translates to:
  /// **'عقدي للذكاء القانوني'**
  String get brandTagline;
}

class _AuthL10nDelegate extends LocalizationsDelegate<AuthL10n> {
  const _AuthL10nDelegate();

  @override
  Future<AuthL10n> load(Locale locale) {
    return SynchronousFuture<AuthL10n>(lookupAuthL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AuthL10nDelegate old) => false;
}

AuthL10n lookupAuthL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AuthL10nAr();
    case 'en':
      return AuthL10nEn();
  }

  throw FlutterError(
    'AuthL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

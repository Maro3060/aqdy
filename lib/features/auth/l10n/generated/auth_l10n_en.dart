// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'auth_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AuthL10nEn extends AuthL10n {
  AuthL10nEn([String locale = 'en']) : super(locale);

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to review your contracts';

  @override
  String get emailHint => 'Email';

  @override
  String get passwordHint => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get loginButton => 'Login';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get noAccountPrompt => 'Don\'t have an account?';

  @override
  String get goToSignUp => 'Sign up';

  @override
  String get signUpTitle => 'Create your account';

  @override
  String get signUpSubtitle => 'Check contracts before you sign them';

  @override
  String get fullNameHint => 'Full name';

  @override
  String get genderLabel => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get ageHint => 'Age';

  @override
  String get createAccountButton => 'Create Account';

  @override
  String get signUpWithGoogle => 'Sign up with Google';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get goToLogin => 'Login';

  @override
  String get completeProfileTitle => 'Complete your profile';

  @override
  String get completeProfileSubtitle => 'A few details before you start';

  @override
  String get completeProfileButton => 'Continue';

  @override
  String get errorRequired => 'This field is required';

  @override
  String get errorInvalidEmail => 'Enter a valid email address';

  @override
  String get errorPasswordTooShort => 'Use at least 6 characters';

  @override
  String get errorGenderRequired => 'Choose your gender';

  @override
  String get errorAgeRange => 'Enter an age between 13 and 120';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password';

  @override
  String get errorEmailInUse => 'An account already uses this email';

  @override
  String get errorWeakPassword => 'Choose a stronger password';

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorTooManyRequests => 'Too many attempts. Try again later';

  @override
  String get errorUnknown => 'Something went wrong. Try again';

  @override
  String get errorProfileNotSaved =>
      'Your account was created, but your details were not saved. Try again';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPasswordTitle => 'Reset your password';

  @override
  String get resetPasswordBody =>
      'Enter your email and we will send you a link to choose a new password.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetLinkSent =>
      'If an account uses this email, we sent it a link to reset the password';
}

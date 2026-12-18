import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/l10n/generated/auth_l10n.dart';

/// Text for the auth form errors.
extension AuthMessages on AuthL10n {
  String? fieldErrorText(FieldError? error) => switch (error) {
    null => null,
    FieldError.required => errorRequired,
    FieldError.invalidEmail => errorInvalidEmail,
    FieldError.passwordTooShort => errorPasswordTooShort,
    FieldError.genderRequired => errorGenderRequired,
    FieldError.ageOutOfRange => errorAgeRange,
  };

  /// Null for no error and for a closed Google sheet.
  String? errorText(AuthErrorCode? code) => switch (code) {
    null || AuthErrorCode.cancelled => null,
    AuthErrorCode.invalidCredentials => errorInvalidCredentials,
    AuthErrorCode.emailInUse => errorEmailInUse,
    AuthErrorCode.weakPassword => errorWeakPassword,
    AuthErrorCode.network => errorNetwork,
    AuthErrorCode.tooManyRequests => errorTooManyRequests,
    AuthErrorCode.profileNotSaved => errorProfileNotSaved,
    AuthErrorCode.unknown => errorUnknown,
  };
}

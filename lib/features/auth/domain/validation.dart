import 'package:aqdy/features/auth/domain/entities/profile.dart';

/// Form errors, turned into text by the presentation layer.
enum FieldError {
  required,
  invalidEmail,
  passwordTooShort,
  genderRequired,
  ageOutOfRange,
}

/// Firebase's own minimum.
const minPasswordLength = 6;
const minAge = 13;
const maxAge = 120;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

FieldError? validateEmail(String value) {
  final email = value.trim();
  if (email.isEmpty) return FieldError.required;
  return _emailPattern.hasMatch(email) ? null : FieldError.invalidEmail;
}

FieldError? validatePassword(String value) {
  if (value.isEmpty) return FieldError.required;
  return value.length < minPasswordLength ? FieldError.passwordTooShort : null;
}

FieldError? validateFullName(String value) =>
    value.trim().isEmpty ? FieldError.required : null;

FieldError? validateGender(Gender? value) =>
    value == null ? FieldError.genderRequired : null;

FieldError? validateAge(String value) {
  if (value.trim().isEmpty) return FieldError.required;
  final age = parseAge(value);
  return age == null || age < minAge || age > maxAge
      ? FieldError.ageOutOfRange
      : null;
}

int? parseAge(String value) => int.tryParse(value.trim());

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:equatable/equatable.dart';

enum AuthField { fullName, gender, age, email, password }

/// State of the login, sign-up and complete-profile forms.
sealed class AuthFormState extends Equatable {
  const AuthFormState();

  @override
  List<Object?> get props => [];
}

final class AuthFormIdle extends AuthFormState {
  const AuthFormIdle();
}

final class AuthFormSubmitting extends AuthFormState {
  const AuthFormSubmitting();
}

/// Field errors from validation, or an [error] from Firebase or the profile.
final class AuthFormFailure extends AuthFormState {
  const AuthFormFailure({this.error, this.fieldErrors = const {}});

  final AuthErrorCode? error;
  final Map<AuthField, FieldError> fieldErrors;

  @override
  List<Object?> get props => [error, fieldErrors];
}

final class AuthFormSuccess extends AuthFormState {
  const AuthFormSuccess(this.outcome);

  final SignInOutcome outcome;

  @override
  List<Object?> get props => [outcome];
}

/// Keeps only the checks that failed.
Map<AuthField, FieldError> failedChecks(Map<AuthField, FieldError?> checks) => {
  for (final MapEntry(:key, :value) in checks.entries) key: ?value,
};

/// Checks of the profile fields shared by sign-up and complete profile.
Map<AuthField, FieldError?> profileChecks({
  required String fullName,
  required Gender? gender,
  required String age,
}) => {
  AuthField.fullName: validateFullName(fullName),
  AuthField.gender: validateGender(gender),
  AuthField.age: validateAge(age),
};

/// Success goes to its destination; a closed Google sheet returns to idle.
AuthFormState stateForSignIn(Result<SignInOutcome> result) => result.when(
  success: AuthFormSuccess.new,
  failure: (failure) => switch (authErrorCodeOf(failure)) {
    AuthErrorCode.cancelled => const AuthFormIdle(),
    final code => AuthFormFailure(error: code),
  },
);

extension AuthFormStateX on AuthFormState {
  bool get isSubmitting => this is AuthFormSubmitting;

  AuthErrorCode? get formError => switch (this) {
    AuthFormFailure(:final error) => error,
    _ => null,
  };

  FieldError? fieldError(AuthField field) => switch (this) {
    AuthFormFailure(:final fieldErrors) => fieldErrors[field],
    _ => null,
  };
}

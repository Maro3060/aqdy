import 'package:aqdy/core/error/failures.dart';

enum AuthErrorCode {
  invalidCredentials,
  emailInUse,
  weakPassword,
  network,
  tooManyRequests,

  /// The user closed the Google sheet: not shown as an error.
  cancelled,

  /// Sign-up made the account but saving the profile failed.
  profileNotSaved,
  unknown,
}

/// The code to show for any failure: auth codes as they are, a lost
/// connection as [AuthErrorCode.network], everything else as unknown.
AuthErrorCode authErrorCodeOf(Failure failure) => switch (failure) {
  AuthFailure(:final code) => code,
  NetworkFailure() => AuthErrorCode.network,
  _ => AuthErrorCode.unknown,
};

/// A sign-in or sign-up failure. The message is only the code name: it never
/// carries the email or Firebase's own text.
final class AuthFailure extends Failure {
  const AuthFailure(this.code) : super('auth');

  final AuthErrorCode code;

  @override
  List<Object?> get props => [code];
}

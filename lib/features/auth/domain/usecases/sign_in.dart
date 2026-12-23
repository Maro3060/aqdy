import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/entities/auth_user.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';

/// Signs in, then reads the profile to decide where the user goes next.
class SignIn {
  const SignIn(this._auth, this._profiles);

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  Future<Result<SignInOutcome>> withEmail({
    required String email,
    required String password,
  }) async => _then(await _auth.signIn(email: email, password: password));

  Future<Result<SignInOutcome>> withGoogle() async =>
      _then(await _auth.signInWithGoogle());

  Future<Result<SignInOutcome>> _then(Result<AuthUser> signedIn) async {
    switch (signedIn) {
      case ResultFailure(:final failure):
        return Result.failure(failure);
      case Success(value: final user):
        final profile = await _profiles.getProfile();
        return profile.when(
          failure: Result.failure,
          success: (profile) => Result.success(
            profile.isComplete
                ? const SignInOutcome(AuthDestination.home)
                : SignInOutcome(
                    AuthDestination.completeProfile,
                    prefillName: profile.fullName ?? user.displayName,
                  ),
          ),
        );
    }
  }
}

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignUpCubit extends Cubit<AuthFormState> {
  SignUpCubit(this._auth, this._profiles, this._signIn, {this._onProfileSaved})
    : super(const AuthFormIdle());

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final SignIn _signIn;
  final void Function()? _onProfileSaved;

  /// Set once Firebase made the account, so a retry only saves the profile.
  bool _accountCreated = false;

  Future<void> submit({
    required String fullName,
    required Gender? gender,
    required String age,
    required String email,
    required String password,
    required String locale,
  }) async {
    if (state is AuthFormSubmitting) return;
    final errors = failedChecks({
      ...profileChecks(fullName: fullName, gender: gender, age: age),
      AuthField.email: validateEmail(email),
      AuthField.password: validatePassword(password),
    });
    if (errors.isNotEmpty) return emit(AuthFormFailure(fieldErrors: errors));

    emit(const AuthFormSubmitting());
    if (!_accountCreated) {
      final created = await _auth.signUp(email: email, password: password);
      if (created case ResultFailure(:final failure)) {
        return _emit(AuthFormFailure(error: authErrorCodeOf(failure)));
      }
      _accountCreated = true;
    }

    final saved = await _profiles.updateProfile(
      fullName: fullName.trim(),
      gender: gender,
      age: parseAge(age),
      locale: locale,
    );
    if (saved is Success) _onProfileSaved?.call();
    _emit(
      saved.when(
        success: (_) =>
            const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
        failure: (_) =>
            const AuthFormFailure(error: AuthErrorCode.profileNotSaved),
      ),
    );
  }

  Future<void> signInWithGoogle() async {
    if (state is AuthFormSubmitting) return;
    emit(const AuthFormSubmitting());
    _emit(stateForSignIn(await _signIn.withGoogle()));
  }

  void _emit(AuthFormState next) {
    if (!isClosed) emit(next);
  }
}

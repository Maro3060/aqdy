import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Saves the profile fields a Google sign-in left empty.
class CompleteProfileCubit extends Cubit<AuthFormState> {
  CompleteProfileCubit(this._profiles, {this._onProfileSaved})
    : super(const AuthFormIdle());

  final ProfileRepository _profiles;
  final void Function()? _onProfileSaved;

  Future<void> submit({
    required String fullName,
    required Gender? gender,
    required String age,
    required String locale,
  }) async {
    if (state is AuthFormSubmitting) return;
    final errors = failedChecks(
      profileChecks(fullName: fullName, gender: gender, age: age),
    );
    if (errors.isNotEmpty) return emit(AuthFormFailure(fieldErrors: errors));

    emit(const AuthFormSubmitting());
    final saved = await _profiles.updateProfile(
      fullName: fullName.trim(),
      gender: gender,
      age: parseAge(age),
      locale: locale,
    );
    if (saved is Success) _onProfileSaved?.call();
    if (isClosed) return;
    emit(
      saved.when(
        success: (_) =>
            const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
        failure: (failure) => AuthFormFailure(error: authErrorCodeOf(failure)),
      ),
    );
  }
}

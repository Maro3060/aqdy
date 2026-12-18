import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// State of the "Forgot password?" sheet.
sealed class PasswordResetState extends Equatable {
  const PasswordResetState();

  @override
  List<Object?> get props => [];
}

final class PasswordResetIdle extends PasswordResetState {
  const PasswordResetIdle();
}

final class PasswordResetSending extends PasswordResetState {
  const PasswordResetSending();
}

/// An [emailError] from validation, or an [error] from Firebase.
final class PasswordResetFailure extends PasswordResetState {
  const PasswordResetFailure({this.emailError, this.error});

  final FieldError? emailError;
  final AuthErrorCode? error;

  @override
  List<Object?> get props => [emailError, error];
}

final class PasswordResetSent extends PasswordResetState {
  const PasswordResetSent();
}

class PasswordResetCubit extends Cubit<PasswordResetState> {
  PasswordResetCubit(this._auth) : super(const PasswordResetIdle());

  final AuthRepository _auth;

  Future<void> send(String email) async {
    if (state is PasswordResetSending) return;
    final emailError = validateEmail(email);
    if (emailError != null) {
      return emit(PasswordResetFailure(emailError: emailError));
    }

    emit(const PasswordResetSending());
    final result = await _auth.sendPasswordReset(email: email);
    if (isClosed) return;
    emit(
      result.when(
        success: (_) => const PasswordResetSent(),
        failure: (failure) =>
            PasswordResetFailure(error: authErrorCodeOf(failure)),
      ),
    );
  }

  /// Clears the last result before the sheet opens again.
  void reset() => emit(const PasswordResetIdle());
}

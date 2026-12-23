import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginCubit extends Cubit<AuthFormState> {
  LoginCubit(this._signIn) : super(const AuthFormIdle());

  final SignIn _signIn;

  Future<void> submit({required String email, required String password}) async {
    if (state is AuthFormSubmitting) return;
    final errors = failedChecks({
      AuthField.email: validateEmail(email),
      AuthField.password: validatePassword(password),
    });
    if (errors.isNotEmpty) return emit(AuthFormFailure(fieldErrors: errors));

    emit(const AuthFormSubmitting());
    _emit(
      stateForSignIn(await _signIn.withEmail(email: email, password: password)),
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

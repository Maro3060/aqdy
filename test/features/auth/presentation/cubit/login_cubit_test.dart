import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late LoginCubit cubit;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    cubit = LoginCubit(SignIn(auth, profiles));
  });

  tearDown(() => cubit.close());

  test('starts idle', () {
    expect(cubit.state, const AuthFormIdle());
  });

  test('invalid fields fail without calling Firebase', () async {
    final states = await collect(
      cubit,
      () => cubit.submit(email: 'nope', password: '123'),
    );

    expect(states, [
      const AuthFormFailure(
        fieldErrors: {
          AuthField.email: FieldError.invalidEmail,
          AuthField.password: FieldError.passwordTooShort,
        },
      ),
    ]);
    expect(auth.calls, isEmpty);
  });

  test('valid sign-in submits then succeeds with the destination', () async {
    final states = await collect(
      cubit,
      () => cubit.submit(email: 'user@example.com', password: 'secret1'),
    );

    expect(states, [
      const AuthFormSubmitting(),
      const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
    ]);
  });

  test('wrong password shows the error code', () async {
    auth.signInResult = const Result.failure(
      AuthFailure(AuthErrorCode.invalidCredentials),
    );

    final states = await collect(
      cubit,
      () => cubit.submit(email: 'user@example.com', password: 'secret1'),
    );

    expect(
      states.last,
      const AuthFormFailure(error: AuthErrorCode.invalidCredentials),
    );
  });

  test('a profile network failure shows the network error', () async {
    profiles.getResult = const Result.failure(networkFailure);

    final states = await collect(
      cubit,
      () => cubit.submit(email: 'user@example.com', password: 'secret1'),
    );

    expect(states.last, const AuthFormFailure(error: AuthErrorCode.network));
  });

  test('Google sign-in to an incomplete profile asks for it', () async {
    profiles.getResult = const Result.success(Profile());

    final states = await collect(cubit, cubit.signInWithGoogle);

    expect(states, [
      const AuthFormSubmitting(),
      const AuthFormSuccess(
        SignInOutcome(AuthDestination.completeProfile, prefillName: 'Sara Ali'),
      ),
    ]);
  });

  test('closing the Google sheet goes back to idle without an error', () async {
    auth.googleResult = const Result.failure(
      AuthFailure(AuthErrorCode.cancelled),
    );

    final states = await collect(cubit, cubit.signInWithGoogle);

    expect(states, [const AuthFormSubmitting(), const AuthFormIdle()]);
  });

  test('a second submit while submitting is ignored', () async {
    await collect(cubit, () async {
      final first = cubit.submit(
        email: 'user@example.com',
        password: 'secret1',
      );
      await cubit.signInWithGoogle();
      await first;
    });

    expect(auth.calls, ['signIn:user@example.com']);
  });
}

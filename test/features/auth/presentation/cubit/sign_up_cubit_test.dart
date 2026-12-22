import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late SignUpCubit cubit;
  late int profileSaves;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    profileSaves = 0;
    cubit = SignUpCubit(
      auth,
      profiles,
      SignIn(auth, profiles),
      onProfileSaved: () => profileSaves++,
    );
  });

  tearDown(() => cubit.close());

  Future<void> submitValid() => cubit.submit(
    fullName: ' Sara Ali ',
    gender: Gender.female,
    age: '30',
    email: 'user@example.com',
    password: 'secret1',
    locale: 'ar',
  );

  test('every invalid field is reported, nothing is called', () async {
    final states = await collect(
      cubit,
      () => cubit.submit(
        fullName: '',
        gender: null,
        age: '9',
        email: '',
        password: '',
        locale: 'en',
      ),
    );

    expect(states, [
      const AuthFormFailure(
        fieldErrors: {
          AuthField.fullName: FieldError.required,
          AuthField.gender: FieldError.genderRequired,
          AuthField.age: FieldError.ageOutOfRange,
          AuthField.email: FieldError.required,
          AuthField.password: FieldError.required,
        },
      ),
    ]);
    expect(auth.calls, isEmpty);
    expect(profiles.updates, isEmpty);
  });

  test('creates the account, saves the profile and goes home', () async {
    final states = await collect(cubit, submitValid);

    expect(states, [
      const AuthFormSubmitting(),
      const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
    ]);
    expect(auth.calls, ['signUp:user@example.com']);
    expect(profiles.updates, [
      {
        'fullName': 'Sara Ali',
        'gender': Gender.female,
        'age': 30,
        'locale': 'ar',
      },
    ]);
    expect(profileSaves, 1);
  });

  test('email in use is shown and no profile is saved', () async {
    auth.signUpResult = const Result.failure(
      AuthFailure(AuthErrorCode.emailInUse),
    );

    final states = await collect(cubit, submitValid);

    expect(states.last, const AuthFormFailure(error: AuthErrorCode.emailInUse));
    expect(profiles.updates, isEmpty);
    expect(profileSaves, 0);
  });

  test('a failed profile save is retried without a second account', () async {
    profiles.updateResults = [
      const Result.failure(networkFailure),
      const Result.success(completeProfile),
    ];

    final first = await collect(cubit, submitValid);
    expect(
      first.last,
      const AuthFormFailure(error: AuthErrorCode.profileNotSaved),
    );
    expect(profileSaves, 0);

    final second = await collect(cubit, submitValid);
    expect(
      second.last,
      const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
    );

    expect(auth.calls, ['signUp:user@example.com']);
    expect(profiles.updates, hasLength(2));
    expect(profileSaves, 1);
  });

  test('Google sign-up goes through SignIn', () async {
    profiles.getResult = const Result.success(Profile());

    final states = await collect(cubit, cubit.signInWithGoogle);

    expect(
      states.last,
      const AuthFormSuccess(
        SignInOutcome(AuthDestination.completeProfile, prefillName: 'Sara Ali'),
      ),
    );
  });
}

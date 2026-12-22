import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profiles;
  late CompleteProfileCubit cubit;
  late int profileSaves;

  setUp(() {
    profiles = FakeProfileRepository();
    profileSaves = 0;
    cubit = CompleteProfileCubit(
      profiles,
      onProfileSaved: () => profileSaves++,
    );
  });

  tearDown(() => cubit.close());

  test('invalid fields fail without saving', () async {
    final states = await collect(
      cubit,
      () => cubit.submit(fullName: ' ', gender: null, age: '', locale: 'en'),
    );

    expect(states, [
      const AuthFormFailure(
        fieldErrors: {
          AuthField.fullName: FieldError.required,
          AuthField.gender: FieldError.genderRequired,
          AuthField.age: FieldError.required,
        },
      ),
    ]);
    expect(profiles.updates, isEmpty);
    expect(profileSaves, 0);
  });

  test('saves the profile and goes home', () async {
    final states = await collect(
      cubit,
      () => cubit.submit(
        fullName: 'Sara Ali',
        gender: Gender.female,
        age: '30',
        locale: 'en',
      ),
    );

    expect(states, [
      const AuthFormSubmitting(),
      const AuthFormSuccess(SignInOutcome(AuthDestination.home)),
    ]);
    expect(profiles.updates, [
      {
        'fullName': 'Sara Ali',
        'gender': Gender.female,
        'age': 30,
        'locale': 'en',
      },
    ]);
    expect(profileSaves, 1);
  });

  test('a save failure shows its error', () async {
    profiles.updateResults = [const Result.failure(networkFailure)];

    final states = await collect(
      cubit,
      () => cubit.submit(
        fullName: 'Sara Ali',
        gender: Gender.male,
        age: '30',
        locale: 'en',
      ),
    );

    expect(states.last, const AuthFormFailure(error: AuthErrorCode.network));
    expect(profileSaves, 0);
  });
}

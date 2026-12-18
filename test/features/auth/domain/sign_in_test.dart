import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/entities/profile.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late SignIn signIn;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    signIn = SignIn(auth, profiles);
  });

  group('withEmail', () {
    test('complete profile goes home', () async {
      final result = await signIn.withEmail(
        email: 'user@example.com',
        password: 'secret1',
      );

      expect(result, const Result.success(SignInOutcome(AuthDestination.home)));
      expect(auth.calls, ['signIn:user@example.com']);
      expect(profiles.gets, 1);
    });

    test(
      'incomplete profile asks for it, prefilled with the saved name',
      () async {
        profiles.getResult = const Result.success(
          Profile(fullName: 'Saved Name'),
        );

        final result = await signIn.withEmail(
          email: 'user@example.com',
          password: 'secret1',
        );

        expect(
          result,
          const Result.success(
            SignInOutcome(
              AuthDestination.completeProfile,
              prefillName: 'Saved Name',
            ),
          ),
        );
      },
    );

    test('auth failure is returned and the profile is not read', () async {
      const failure = AuthFailure(AuthErrorCode.invalidCredentials);
      auth.signInResult = const Result.failure(failure);

      final result = await signIn.withEmail(
        email: 'user@example.com',
        password: 'secret1',
      );

      expect(result, const Result<SignInOutcome>.failure(failure));
      expect(profiles.gets, 0);
    });

    test('profile failure is returned', () async {
      profiles.getResult = const Result.failure(networkFailure);

      final result = await signIn.withEmail(
        email: 'user@example.com',
        password: 'secret1',
      );

      expect(result, const Result<SignInOutcome>.failure(networkFailure));
    });
  });

  group('withGoogle', () {
    test(
      'new user without a name gets the Google display name prefilled',
      () async {
        profiles.getResult = const Result.success(Profile());

        final result = await signIn.withGoogle();

        expect(auth.calls, ['google']);
        expect(
          result,
          const Result.success(
            SignInOutcome(
              AuthDestination.completeProfile,
              prefillName: 'Sara Ali',
            ),
          ),
        );
      },
    );

    test('complete profile goes home', () async {
      final result = await signIn.withGoogle();

      expect(result, const Result.success(SignInOutcome(AuthDestination.home)));
    });

    test('cancelled is returned as a failure', () async {
      const failure = AuthFailure(AuthErrorCode.cancelled);
      auth.googleResult = const Result.failure(failure);

      final result = await signIn.withGoogle();

      expect(result, const Result<SignInOutcome>.failure(failure));
      expect(profiles.gets, 0);
    });
  });
}

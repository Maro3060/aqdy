import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/auth/domain/auth_failure.dart';
import 'package:aqdy/features/auth/domain/validation.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/collect.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late PasswordResetCubit cubit;

  setUp(() {
    auth = FakeAuthRepository();
    cubit = PasswordResetCubit(auth);
  });

  tearDown(() => cubit.close());

  test('starts idle', () {
    expect(cubit.state, const PasswordResetIdle());
  });

  test('an invalid email fails without calling Firebase', () async {
    final states = await collect(cubit, () => cubit.send('nope'));

    expect(states, [
      const PasswordResetFailure(emailError: FieldError.invalidEmail),
    ]);
    expect(auth.calls, isEmpty);
  });

  test('a valid email sends, then reports sent', () async {
    final states = await collect(cubit, () => cubit.send('user@example.com'));

    expect(states, [const PasswordResetSending(), const PasswordResetSent()]);
    expect(auth.calls, ['reset:user@example.com']);
  });

  test('a Firebase error shows its code', () async {
    auth.resetResult = const Result.failure(AuthFailure(AuthErrorCode.network));

    final states = await collect(cubit, () => cubit.send('user@example.com'));

    expect(
      states.last,
      const PasswordResetFailure(error: AuthErrorCode.network),
    );
  });

  test('a second send while sending is ignored', () async {
    await collect(cubit, () async {
      final first = cubit.send('user@example.com');
      await cubit.send('user@example.com');
      await first;
    });

    expect(auth.calls, ['reset:user@example.com']);
  });

  test('reset goes back to idle', () async {
    await cubit.send('user@example.com');

    cubit.reset();

    expect(cubit.state, const PasswordResetIdle());
  });
}

import 'package:aqdy/features/auth/auth_injection.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

void main() {
  test('registers the repositories, use case and cubits', () {
    final getIt = GetIt.asNewInstance();

    registerAuthDependencies(getIt);

    expect(getIt.isRegistered<AuthRepository>(), isTrue);
    expect(getIt.isRegistered<ProfileRepository>(), isTrue);
    expect(getIt.isRegistered<SignIn>(), isTrue);
    expect(getIt.isRegistered<LoginCubit>(), isTrue);
    expect(getIt.isRegistered<PasswordResetCubit>(), isTrue);
    expect(getIt.isRegistered<SignUpCubit>(), isTrue);
    expect(getIt.isRegistered<CompleteProfileCubit>(), isTrue);
  });
}

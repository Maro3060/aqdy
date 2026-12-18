import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/auth/auth_injection.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/data/datasources/api_profile_data_source.dart';
import 'package:aqdy/features/auth/data/datasources/fake_profile_data_source.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

class _FakeApiClient extends Fake implements ApiClient {}

void main() {
  GetIt setUpGetIt({String baseUrl = ''}) => GetIt.asNewInstance()
    ..registerSingleton(
      AppConfig.resolve(environmentName: 'dev', rawBaseUrl: baseUrl),
    )
    ..registerSingleton<ApiClient>(_FakeApiClient());

  test('registers the repositories, session, use case and cubits', () {
    final getIt = setUpGetIt();

    registerAuthDependencies(getIt);

    expect(getIt.isRegistered<AuthRepository>(), isTrue);
    expect(getIt.isRegistered<AuthSession>(), isTrue);
    expect(getIt.isRegistered<ProfileRepository>(), isTrue);
    expect(getIt.isRegistered<SignIn>(), isTrue);
    expect(getIt.isRegistered<LoginCubit>(), isTrue);
    expect(getIt.isRegistered<PasswordResetCubit>(), isTrue);
    expect(getIt.isRegistered<SignUpCubit>(), isTrue);
    expect(getIt.isRegistered<CompleteProfileCubit>(), isTrue);
  });

  test('uses the fake profile source when there is no backend', () {
    final getIt = setUpGetIt();

    registerAuthDependencies(getIt);

    expect(getIt<ProfileDataSource>(), isA<FakeProfileDataSource>());
  });

  test('uses the real /v1/me when BASE_URL is set', () {
    final getIt = setUpGetIt(baseUrl: 'http://10.0.2.2:8000');

    registerAuthDependencies(getIt);

    expect(getIt<ProfileDataSource>(), isA<ApiProfileDataSource>());
  });
}

import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:aqdy/features/settings/data/datasources/api_settings_data_source.dart';
import 'package:aqdy/features/settings/data/datasources/fake_settings_data_source.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/domain/repositories/settings_repository.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/settings_injection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

class _FakeApiClient extends Fake implements ApiClient {}

void main() {
  GetIt setUpGetIt({String baseUrl = ''}) => GetIt.asNewInstance()
    ..registerSingleton(
      AppConfig.resolve(environmentName: 'dev', rawBaseUrl: baseUrl),
    )
    ..registerSingleton<ApiClient>(_FakeApiClient());

  test('registers the sources, account auth and repository', () {
    final getIt = setUpGetIt();
    addTearDown(getIt.reset);

    registerSettingsDependencies(getIt);

    expect(getIt<SettingsDataSource>(), isA<FakeSettingsDataSource>());
    expect(getIt.isRegistered<AccountAuth>(), isTrue);
    expect(getIt.isRegistered<SettingsRepository>(), isTrue);
    expect(getIt.isRegistered<SettingsCubit>(), isTrue);
  });

  test('uses the real /v1/me source when BASE_URL is set', () {
    final getIt = setUpGetIt(baseUrl: 'http://10.0.2.2:5000');
    addTearDown(getIt.reset);

    registerSettingsDependencies(getIt);

    expect(getIt<SettingsDataSource>(), isA<ApiSettingsDataSource>());
  });
}

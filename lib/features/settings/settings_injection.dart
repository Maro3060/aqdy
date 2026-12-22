import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/features/settings/data/datasources/account_auth.dart';
import 'package:aqdy/features/settings/data/datasources/api_settings_data_source.dart';
import 'package:aqdy/features/settings/data/datasources/fake_settings_data_source.dart';
import 'package:aqdy/features/settings/data/datasources/firebase_account_auth.dart';
import 'package:aqdy/features/settings/data/datasources/settings_data_source.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/domain/repositories/settings_repository.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

/// Registers the settings feature. Called from bootstrap.dart after the core
/// dependencies.
void registerSettingsDependencies(GetIt getIt) {
  getIt
    // The real /v1/me when the app has a BASE_URL; without one (frontend-only
    // work) an in-memory fake.
    ..registerLazySingleton<SettingsDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiSettingsDataSource(getIt())
          : FakeSettingsDataSource(),
    )
    ..registerLazySingleton<AccountAuth>(
      () => FirebaseAccountAuth(FirebaseAuth.instance, getIt<PushService>()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(getIt(), getIt(), const FailureMapper()),
    )
    ..registerLazySingleton<SettingsCubit>(() => SettingsCubit(getIt()));
}

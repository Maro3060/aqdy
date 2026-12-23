import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/subscription/data/datasources/api_subscription_data_source.dart';
import 'package:aqdy/features/subscription/data/datasources/fake_subscription_data_source.dart';
import 'package:aqdy/features/subscription/data/datasources/subscription_data_source.dart';
import 'package:aqdy/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:aqdy/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:get_it/get_it.dart';

/// Registers the subscription feature. Called from bootstrap.dart after the
/// core dependencies.
void registerSubscriptionDependencies(GetIt getIt) {
  getIt
    // The real /v1/me/plan when the app has a BASE_URL; without one
    // (frontend-only work) an in-memory fake.
    ..registerLazySingleton<SubscriptionDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiSubscriptionDataSource(getIt())
          : FakeSubscriptionDataSource(),
    )
    ..registerLazySingleton<SubscriptionRepository>(
      () => SubscriptionRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerLazySingleton<SubscriptionCubit>(
      () => SubscriptionCubit(getIt()),
    );
}

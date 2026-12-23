import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/history/data/datasources/api_history_data_source.dart';
import 'package:aqdy/features/history/data/datasources/fake_history_data_source.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/data/repositories/history_repository_impl.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:get_it/get_it.dart';

/// Registers the history feature. Called from bootstrap.dart after the core
/// dependencies and the auth feature.
void registerHistoryDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<HistoryDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiHistoryDataSource(getIt())
          : FakeHistoryDataSource(),
    )
    ..registerLazySingleton<HistoryRepository>(
      () => HistoryRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerFactory(() => HistoryCubit(getIt()));
}

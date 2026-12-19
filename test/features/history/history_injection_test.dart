import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/history/data/datasources/api_history_data_source.dart';
import 'package:aqdy/features/history/data/datasources/fake_history_data_source.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/data/repositories/history_repository_impl.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:aqdy/features/history/history_injection.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

class _FakeApiClient extends Fake implements ApiClient {}

void main() {
  GetIt setUpGetIt({String baseUrl = ''}) => GetIt.asNewInstance()
    ..registerSingleton(
      AppConfig.resolve(environmentName: 'dev', rawBaseUrl: baseUrl),
    )
    ..registerSingleton<ApiClient>(_FakeApiClient());

  test('registers the fake source, repository and cubit factory', () async {
    final getIt = setUpGetIt();
    addTearDown(getIt.reset);

    registerHistoryDependencies(getIt);

    expect(getIt<HistoryDataSource>(), isA<FakeHistoryDataSource>());
    expect(getIt<HistoryRepository>(), isA<HistoryRepositoryImpl>());
    expect(getIt.isRegistered<HistoryCubit>(), isTrue);
    final first = getIt<HistoryCubit>();
    final second = getIt<HistoryCubit>();
    expect(identical(first, second), isFalse);
    await first.close();
    await second.close();
  });

  test('uses the real /v1/chats endpoints when BASE_URL is set', () async {
    final getIt = setUpGetIt(baseUrl: 'http://10.0.2.2:8000');
    addTearDown(getIt.reset);

    registerHistoryDependencies(getIt);

    expect(getIt<HistoryDataSource>(), isA<ApiHistoryDataSource>());
  });
}

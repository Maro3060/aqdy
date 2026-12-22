import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/notifications/data/datasources/api_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:aqdy/features/notifications/notifications_injection.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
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

    registerNotificationsDependencies(getIt);

    expect(
      getIt<NotificationsDataSource>(),
      isA<FakeNotificationsDataSource>(),
    );
    expect(
      getIt<NotificationsRepository>(),
      isA<NotificationsRepositoryImpl>(),
    );
    expect(getIt.isRegistered<NotificationsCubit>(), isTrue);
    final first = getIt<NotificationsCubit>();
    final second = getIt<NotificationsCubit>();
    expect(identical(first, second), isFalse);
    await first.close();
    await second.close();
  });

  test('uses the real /v1/notifications endpoints when BASE_URL is set', () {
    final getIt = setUpGetIt(baseUrl: 'http://10.0.2.2:8000');
    addTearDown(getIt.reset);

    registerNotificationsDependencies(getIt);

    expect(getIt<NotificationsDataSource>(), isA<ApiNotificationsDataSource>());
  });
}

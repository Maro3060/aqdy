import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/notifications/data/datasources/api_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/datasources/fake_notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/datasources/notifications_data_source.dart';
import 'package:aqdy/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aqdy/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:get_it/get_it.dart';

/// Registers the notifications feature dependencies. Called from the
/// composition root after core dependencies are registered.
void registerNotificationsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<NotificationsDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiNotificationsDataSource(getIt())
          : FakeNotificationsDataSource(),
    )
    ..registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepositoryImpl(
        getIt(),
        const FailureMapper(),
      ),
    )
    ..registerLazySingleton<NotificationsCubit>(
      () => NotificationsCubit(getIt()),
    );
}

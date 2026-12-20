import 'package:aqdy/bootstrap.dart';
import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

void main() {
  test('registerFeatureDependencies registers every feature', () {
    final getIt = GetIt.asNewInstance()
      ..registerSingleton(AppConfig.resolve(environmentName: 'dev'));
    addTearDown(getIt.reset);

    registerFeatureDependencies(getIt);

    expect(getIt.isRegistered<AuthSession>(), isTrue);
    expect(getIt.isRegistered<ChatDataSource>(), isTrue);
    expect(getIt.isRegistered<HistoryDataSource>(), isTrue);
    expect(getIt.isRegistered<NotificationsCubit>(), isTrue);
    expect(getIt.isRegistered<RemindersDataSource>(), isTrue);
    expect(getIt.isRegistered<SettingsCubit>(), isTrue);
    expect(getIt.isRegistered<SubscriptionCubit>(), isTrue);
  });
}

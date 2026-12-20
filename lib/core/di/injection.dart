import 'dart:io' show Platform;
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:aqdy/core/network/connection_interceptor.dart';
import 'package:aqdy/core/network/connection_probe.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/network/dio_factory.dart';
import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:aqdy/core/network/sse_reader.dart';
import 'package:aqdy/core/services/notifications/firebase_push_client.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';

import 'package:aqdy/core/services/storage/flutter_secure_store.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/core/services/storage/secure_store.dart';
import 'package:aqdy/core/services/storage/shared_preferences_store.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final getIt = GetIt.instance;

/// Registers dependencies owned by core.
///
/// Feature dependencies are registered separately by each feature's own
/// registration function and composed in bootstrap.dart.
Future<void> configureCoreDependencies() async {
  // Read configuration eagerly so invalid production configuration fails
  // during application startup.
  final appConfig = AppConfig.fromEnvironment();

  getIt.registerSingleton<AppConfig>(appConfig);

  getIt.registerSingleton<DioExceptionMapper>(const DioExceptionMapper());

  getIt.registerLazySingleton<IdTokenProvider>(
    () => FirebaseIdTokenProvider(FirebaseAuth.instance),
  );

  // Without a backend there is nothing to reach, so it stays online.
  getIt.registerLazySingleton<ConnectionCubit>(() {
    final baseUrl = getIt<AppConfig>().baseUrl;
    final probe = baseUrl == null ? null : ConnectionProbe(baseUrl);
    return ConnectionCubit(
      isServerUp: probe?.isServerUp ?? () async => true,
      hasInternet: probe?.hasInternet ?? () async => true,
    );
  });

  // Dio is not created until real networking is first requested.
  // Therefore, frontend-only development works without BASE_URL.
  getIt.registerLazySingleton<Dio>(
    () => DioFactory(
      getIt<AppConfig>(),
      tokenProvider: () => getIt<IdTokenProvider>(),
    ).create()..interceptors.add(ConnectionInterceptor(getIt())),
  );

  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(getIt<Dio>(), getIt<DioExceptionMapper>()),
  );

  getIt.registerLazySingleton<SseReader>(
    () => SseReader(getIt<Dio>(), getIt<DioExceptionMapper>()),
  );

  getIt.registerLazySingleton<PushClient>(
    () => FirebasePushClient(
      auth: FirebaseAuth.instance,
      messaging: FirebaseMessaging.instance,
      notifications: FlutterLocalNotificationsPlugin(),
    ),
  );

  getIt.registerLazySingleton<PushService>(
    () => PushService(
      client: getIt<PushClient>(),
      apiClient: () => getIt<ApiClient>(),
      hasBackend: getIt<AppConfig>().hasBackend,
      platform: Platform.operatingSystem,
    ),
  );

  getIt.registerLazySingleton<PreferencesStore>(
    () => SharedPreferencesStore(SharedPreferencesAsync()),
  );
  getIt.registerSingleton<SecureStore>(
    const FlutterSecureStore(FlutterSecureStorage()),
  );
  // Starts in the device language when it is Arabic; bootstrap.dart then
  // restores the user's saved choice before the first frame.
  getIt.registerLazySingleton<LocaleCubit>(
    () => LocaleCubit(
      getIt<PreferencesStore>(),
      fallback: PlatformDispatcher.instance.locale.languageCode == 'ar'
          ? const Locale('ar')
          : const Locale('en'),
    ),
  );
  getIt.registerLazySingleton<ThemeModeCubit>(
    () => ThemeModeCubit(getIt<PreferencesStore>()),
  );
  // Register storage, logging, notification, and preference services here
  // after their implementations are added.
}

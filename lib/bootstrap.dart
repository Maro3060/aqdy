// PROTECTED shared file. Change only via PR proposal (see AGENTS.md).
//
// bootstrap.dart has ONE job: everything that must happen BEFORE the first frame,
// then call runApp. No widgets, no routes, no themes here.

import 'dart:developer';
import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/logging/app_bloc_observer.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_injection.dart';
import 'package:aqdy/features/chat/chat_injection.dart';
import 'package:aqdy/features/history/history_injection.dart';
import 'package:aqdy/features/notifications/notifications_injection.dart';
import 'package:aqdy/features/reminders/reminders_injection.dart';
import 'package:aqdy/features/settings/settings_injection.dart';
import 'package:aqdy/features/subscription/subscription_injection.dart';
import 'package:get_it/get_it.dart';

/// Registers every feature dependency used by the app.
///
/// Called from [bootstrap] after the core dependencies are registered, so
/// `App` can build every feature's routes and shell widgets.
void registerFeatureDependencies(GetIt getIt) {
  registerAuthDependencies(getIt);
  registerChatDependencies(getIt);
  registerHistoryDependencies(getIt);
  registerNotificationsDependencies(getIt);
  registerRemindersDependencies(getIt);
  registerSettingsDependencies(getIt);
  registerSubscriptionDependencies(getIt);
}

Future<void> bootstrap(Widget Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Global error handling. Log the error only: never log contract contents.
  FlutterError.onError = (details) {
    log(
      details.exceptionAsString(),
      stackTrace: details.stack,
      name: 'FlutterError',
    );
    // TODO: report to your crash service
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log('$error', stackTrace: stack, name: 'PlatformError');
    return true; // handled
  };

  // 2. SDKs that must be ready before the UI (uncomment what you use).
  //    Firebase reads the native config files (google-services.json / GoogleService-Info.plist).
  await Firebase.initializeApp();

  // 3. Dependency injection (make setupDI return Future<void>).
  // await setupDI();
  await configureCoreDependencies();

  // 4. Bloc observer: logs only type names and stack traces (never state or
  //    event payloads, which can contain contract text), outside production.
  if (getIt<AppConfig>().enableLogging) {
    Bloc.observer = AppBlocObserver();
  }

  registerFeatureDependencies(getIt);
  await getIt<PushService>().start();

  // 5. Saved app language and theme, so the first frame is already in them.
  await getIt<LocaleCubit>().load();
  await getIt<ThemeModeCubit>().load();

  runApp(builder());

  // 6. Notification permission prompt after the first frame so the initial
  //    screen is visible before the OS dialog appears. Push listeners and the
  //    cold-start initial tap are already active from start() above.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Permission result is non-critical; a denial must not crash the app.
    // ignore: unawaited_futures
    getIt<PushService>().requestPermission();
  });
}

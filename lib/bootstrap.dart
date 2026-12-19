// PROTECTED shared file. Change only via PR proposal (see AGENTS.md).
//
// bootstrap.dart has ONE job: everything that must happen BEFORE the first frame,
// then call runApp. No widgets, no routes, no themes here.

import 'dart:developer';
import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_injection.dart';
import 'package:aqdy/features/settings/settings_injection.dart';
import 'package:aqdy/features/subscription/subscription_injection.dart';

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

  // 2. Bloc observer: logs transitions/errors for every Bloc and Cubit.
  //    Keep it free of state payloads (they can contain contract text).
  // Bloc.observer = AppBlocObserver();

  // 3. SDKs that must be ready before the UI (uncomment what you use).
  //    Firebase reads the native config files (google-services.json / GoogleService-Info.plist).
  await Firebase.initializeApp();

  // 4. Dependency injection (make setupDI return Future<void>).
  // await setupDI();
  await configureCoreDependencies();
  registerAuthDependencies(getIt);
  registerSettingsDependencies(getIt);
  registerSubscriptionDependencies(getIt);
  await getIt<PushService>().start();

  // 5. Saved app language and theme, so the first frame is already in them.
  await getIt<LocaleCubit>().load();
  await getIt<ThemeModeCubit>().load();

  runApp(builder());
}

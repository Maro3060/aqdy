// PROTECTED shared file. Change only via PR proposal (see AGENTS.md).
//
// main.dart has ONE job: be the entry point.
// No setup, no providers, no widgets. That all lives in bootstrap.dart / app.dart.

import 'package:aqdy/app.dart';
import 'package:aqdy/bootstrap.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/reminders/data/reminder_scheduler.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';

Future<void> main() => bootstrap(
  () => App(
    localeCubit: getIt<LocaleCubit>(),
    authSession: getIt<AuthSession>(),
    themeModeCubit: getIt<ThemeModeCubit>(),
    connectionCubit: getIt<ConnectionCubit>(),
    settingsCubit: getIt<SettingsCubit>(),
    subscriptionCubit: getIt<SubscriptionCubit>(),
    reminderScheduler: getIt<ReminderScheduler>(),
    pushTaps: getIt<PushService>().notificationTaps,
  ),
);

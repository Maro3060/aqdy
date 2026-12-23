import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/features/chat/chat_injection.dart';
import 'package:aqdy/features/history/history_injection.dart';
import 'package:aqdy/features/notifications/notifications_injection.dart';
import 'package:aqdy/features/reminders/reminders_injection.dart';
import 'package:get_it/get_it.dart';

/// Registers the fake feature dependencies used by app-level tests.
///
/// The app composition root expects chat, history, notifications and
/// reminders to be registered before `App` builds its shell. Tests that focus
/// on another feature still pay that setup cost so the real shell renders.
void registerFakeFeatureDependencies(GetIt getIt) {
  if (!getIt.isRegistered<AppConfig>()) {
    getIt.registerSingleton(AppConfig.resolve(environmentName: 'dev'));
  }
  registerChatDependencies(getIt);
  registerHistoryDependencies(getIt);
  registerNotificationsDependencies(getIt);
  registerRemindersDependencies(getIt);
}

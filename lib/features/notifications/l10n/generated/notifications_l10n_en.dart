// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'notifications_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class NotificationsL10nEn extends NotificationsL10n {
  NotificationsL10nEn([String locale = 'en']) : super(locale);

  @override
  String get notificationAnalysisReady => 'Analysis ready';

  @override
  String get notificationAnalysisFailed => 'Analysis failed';

  @override
  String get notificationReminderDue => 'Reminder';

  @override
  String notificationReviewReady(String title) {
    return 'Your review of \"$title\" is ready.';
  }

  @override
  String get notificationReviewReadyFallback => 'Your review is ready.';

  @override
  String notificationReminderDueBody(String title) {
    return 'Your reminder \"$title\" is due.';
  }

  @override
  String get notificationReminderDueFallback => 'Your reminder is due.';

  @override
  String get notificationFailedGeneric => 'Open the chat to try again.';

  @override
  String get navNotificationsLabel => 'Notifications';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get filterAll => 'All';

  @override
  String get filterAnalyses => 'Analyses';

  @override
  String get filterReminders => 'Reminders';

  @override
  String get groupToday => 'Today';

  @override
  String get groupEarlier => 'Earlier';

  @override
  String get emptyNotifications => 'No notifications';

  @override
  String get retry => 'Try again';

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorGeneric => 'Something went wrong. Try again';
}

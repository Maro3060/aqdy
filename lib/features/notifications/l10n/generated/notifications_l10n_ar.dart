// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'notifications_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class NotificationsL10nAr extends NotificationsL10n {
  NotificationsL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get notificationAnalysisReady => 'التحليل جاهز';

  @override
  String get notificationAnalysisFailed => 'فشل التحليل';

  @override
  String get notificationReminderDue => 'تذكير';

  @override
  String notificationReviewReady(String title) {
    return 'مراجعتك لـ \"$title\" جاهزة.';
  }

  @override
  String notificationReminderDueBody(String title) {
    return 'حان موعد تذكيرك \"$title\".';
  }

  @override
  String get notificationFailedGeneric => 'فشل التحليل';

  @override
  String get navNotificationsLabel => 'الإشعارات';
}

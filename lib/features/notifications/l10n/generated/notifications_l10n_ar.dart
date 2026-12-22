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
  String get notificationReviewReadyFallback => 'مراجعتك جاهزة.';

  @override
  String notificationReminderDueBody(String title) {
    return 'حان موعد تذكيرك \"$title\".';
  }

  @override
  String get notificationReminderDueFallback => 'حان موعد تذكيرك.';

  @override
  String get notificationFailedGeneric => 'افتح المحادثة وحاول مرة أخرى.';

  @override
  String get navNotificationsLabel => 'الإشعارات';

  @override
  String get markAllRead => 'تحديد الكل كمقروء';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterAnalyses => 'التحليلات';

  @override
  String get filterReminders => 'التذكيرات';

  @override
  String get groupToday => 'اليوم';

  @override
  String get groupEarlier => 'سابقاً';

  @override
  String get emptyNotifications => 'لا توجد إشعارات';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorGeneric => 'حدث خطأ ما. حاول مرة أخرى';
}

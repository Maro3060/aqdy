// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'shared_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SharedL10nAr extends SharedL10n {
  SharedL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Aqdy';

  @override
  String get appBadge => 'AI';

  @override
  String get languageNameEn => 'EN';

  @override
  String get languageNameAr => 'عربي';

  @override
  String get languageSwitchTooltip => 'تغيير اللغة';

  @override
  String get timeJustNow => 'الآن';

  @override
  String timeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String timeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
    );
    return '$_temp0';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String get sendMessageLabel => 'إرسال الرسالة';

  @override
  String get attachFileLabel => 'إرفاق ملف';

  @override
  String get voiceInputLabel => 'إدخال صوتي';

  @override
  String get newChatLabel => 'محادثة جديدة';

  @override
  String get historyLabel => 'السجل';

  @override
  String get notificationsLabel => 'الإشعارات';

  @override
  String get remindMeLabel => 'ذكّرني';

  @override
  String get settingsLabel => 'الإعدادات';

  @override
  String get openMenuTooltip => 'فتح القائمة';

  @override
  String get routeNotFound => 'هذه الصفحة غير موجودة.';

  @override
  String get connectionOffline => 'لا يوجد اتصال بالإنترنت';

  @override
  String get connectionServerDown => 'تعذّر الوصول إلى الخادم';

  @override
  String get connectionRetry => 'إعادة المحاولة';
}

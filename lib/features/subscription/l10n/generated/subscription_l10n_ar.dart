// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'subscription_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SubscriptionL10nAr extends SubscriptionL10n {
  SubscriptionL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get subscriptionTitle => 'الاشتراك';

  @override
  String get heroTitle => 'خطةك';

  @override
  String get heroSubtitle => 'اختر الخطة التي تناسب احتياجاتك القانونية.';

  @override
  String get planStandard => 'قياسي';

  @override
  String get planPro => 'احترافي';

  @override
  String get planActive => 'نشط';

  @override
  String get planMostPopular => 'الأكثر رواجًا';

  @override
  String get upgradeToPro => 'الترقية إلى محترف';

  @override
  String get switchToStandard => 'التبديل إلى قياسي';

  @override
  String get currentPlan => 'الخطة الحالية';

  @override
  String get usageScans => 'الفحوصات';

  @override
  String get usageExports => 'التصديرات';

  @override
  String get usageUnlimited => 'غير محدود';

  @override
  String usageRatio(int used, int limit) {
    return '$used / $limit';
  }

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get retry => 'المحاولة مرة أخرى';
}

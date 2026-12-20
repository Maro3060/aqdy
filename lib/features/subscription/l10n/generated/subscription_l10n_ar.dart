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
  String get heroTitle => 'خطتك';

  @override
  String get heroSubtitle => 'اختر الخطة التي تناسب احتياجاتك القانونية.';

  @override
  String get planStandard => 'قياسي';

  @override
  String get planStandardSubtitle => 'فحوصات أساسية للعقود، سرعة ذكاء اصطناعي قياسية، تصدير PDF محدود شهريًا';

  @override
  String get planPro => 'احترافي';

  @override
  String get planProSubtitle => 'فحوصات غير محدودة، تحليل عميق للاستغلال والثغرات القانونية، معالجة ذات أولوية، تصدير غير محدود لملفات PDF المسطحة، وتذكيرات متقدمة بالعقود';

  @override
  String get planMostPopular => 'الأكثر رواجًا';

  @override
  String get upgradeToPro => 'الترقية إلى محترف';

  @override
  String get switchToStandard => 'التبديل إلى قياسي';

  @override
  String get currentPlan => 'الخطة الحالية';

  @override
  String get planProFeatureScans => 'فحوصات غير محدودة للعقود';

  @override
  String get planProFeatureAnalysis => 'تحليل عميق للاستغلال والثغرات القانونية';

  @override
  String get planProFeaturePriority => 'معالجة ذات أولوية';

  @override
  String get planProFeatureExports => 'تصدير غير محدود لملفات PDF المسطحة';

  @override
  String get planProFeatureReminders => 'تذكيرات متقدمة بالعقود';

  @override
  String get planStandardFeatureScans => 'فحوصات أساسية للعقود';

  @override
  String get planStandardFeatureSpeed => 'سرعة ذكاء اصطناعي قياسية';

  @override
  String get planStandardFeatureExports => 'تصدير PDF محدود شهريًا';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get retry => 'المحاولة مرة أخرى';
}

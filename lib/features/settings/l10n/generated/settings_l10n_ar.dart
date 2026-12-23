// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'settings_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SettingsL10nAr extends SettingsL10n {
  SettingsL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get cancel => 'إلغاء';

  @override
  String get close => 'إغلاق';

  @override
  String get retry => 'المحاولة مرة أخرى';

  @override
  String get loadProfileError => 'تعذر تحميل ملفك الشخصي';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorReauthRequired => 'يرجى تسجيل الدخول مرة أخرى قبل حذف حسابك';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get switchAccountTooltip => 'تبديل الحساب';

  @override
  String get switchAccountTitle => 'تبديل الحساب';

  @override
  String get switchAccountCurrent => 'الحساب الحالي';

  @override
  String get switchAccountBody => 'لاستخدام حساب آخر، سجّل الخروج أولًا ثم سجّل الدخول مجددًا.';

  @override
  String get switchAccountAction => 'تسجيل الخروج والتبديل';

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get languageTitle => 'اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get planTitle => 'الخطة';

  @override
  String get planStandard => 'قياسي';

  @override
  String get planPro => 'احترافي';

  @override
  String get planActive => 'نشط';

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
  String get managePlan => 'إدارة الخطة';

  @override
  String get billingTitle => 'طرق الدفع';

  @override
  String get addPaymentMethod => 'إضافة طريقة دفع';

  @override
  String get paymentModalTitle => 'إضافة طريقة دفع';

  @override
  String get paymentPayPal => 'PayPal';

  @override
  String get paymentGooglePay => 'Google Pay';

  @override
  String get paymentOrPayWithCard => 'أو ادفع بالبطاقة';

  @override
  String get paymentCardholderLabel => 'اسم حامل البطاقة';

  @override
  String get paymentCardholderHint => 'الاسم على البطاقة';

  @override
  String get paymentCardNumberLabel => 'رقم البطاقة';

  @override
  String get paymentCardNumberHint => '1234 5678 9012 3456';

  @override
  String get paymentExpiryLabel => 'تاريخ الانتهاء';

  @override
  String get paymentExpiryHint => 'MM/YY';

  @override
  String get paymentCvvLabel => 'CVV';

  @override
  String get paymentCvvHint => '123';

  @override
  String get paymentSave => 'حفظ';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف الحساب؟';

  @override
  String get deleteAccountBody => 'سيؤدي هذا إلى حذف محادثاتك وتحليلاتك وتذكيراتك وحسابك نهائيًا. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteAccountConfirm => 'حذف';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get versionLabel => 'الإصدار 1.0.0';
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'reminders_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class RemindersL10nAr extends RemindersL10n {
  RemindersL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get screenTitle => 'ذكّرني';

  @override
  String get upcomingTab => 'القادمة';

  @override
  String get pastTab => 'السابقة';

  @override
  String get createReminderButton => 'إنشاء تذكير';

  @override
  String get statusSent => 'تم الإرسال';

  @override
  String get statusDueNow => 'مستحق الآن';

  @override
  String statusInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خلال $count يوم',
      few: 'خلال $count أيام',
      two: 'خلال يومين',
      one: 'خلال يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String statusInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خلال $count ساعة',
      few: 'خلال $count ساعات',
      two: 'خلال ساعتين',
      one: 'خلال ساعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String statusInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خلال $count دقيقة',
      few: 'خلال $count دقائق',
      two: 'خلال دقيقتين',
      one: 'خلال دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get linkedContractLabel => 'العقد المرتبط';

  @override
  String get untitledContract => 'عقد بلا عنوان';

  @override
  String get moreOptionsTooltip => 'خيارات إضافية';

  @override
  String get editAction => 'تعديل';

  @override
  String get deleteAction => 'حذف';

  @override
  String get deleteDialogTitle => 'حذف التذكير؟';

  @override
  String get deleteDialogMessage =>
      'سيتم حذف هذا التذكير. لا يمكن التراجع عن ذلك.';

  @override
  String get cancelButton => 'إلغاء';

  @override
  String get newReminderTitle => 'تذكير جديد';

  @override
  String get editReminderTitle => 'تعديل التذكير';

  @override
  String get closeTooltip => 'إغلاق';

  @override
  String get reminderNameLabel => 'اسم التذكير';

  @override
  String get reminderNameHint => 'مثال: موعد التجديد';

  @override
  String get selectContractLabel => 'اختر العقد';

  @override
  String get contractHint => 'اختر عقدًا من القائمة';

  @override
  String get contractLoading => 'جارٍ تحميل العقود…';

  @override
  String get contractsLoadError => 'تعذر تحميل العقود';

  @override
  String get retryButton => 'إعادة المحاولة';

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get timeLabel => 'الوقت';

  @override
  String get saveButton => 'حفظ';

  @override
  String get errorNameRequired => 'أدخل اسم التذكير';

  @override
  String get errorNameTooLong => 'استخدم 100 حرف أو أقل';

  @override
  String get errorContractRequired => 'اختر عقدًا';

  @override
  String get errorDateTimeNotFuture => 'اختر تاريخًا ووقتًا في المستقبل';

  @override
  String get errorValidation => 'تحقق من بيانات التذكير وحاول مرة أخرى';

  @override
  String get errorNotFound => 'لم يتم العثور على التذكير أو العقد';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorGeneric => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get emptyUpcoming => 'لا توجد تذكيرات قادمة';

  @override
  String get emptyPast => 'لا توجد تذكيرات سابقة';

  @override
  String get loadingLabel => 'جارٍ تحميل التذكيرات';

  @override
  String get notificationTitle => 'تذكير';
}

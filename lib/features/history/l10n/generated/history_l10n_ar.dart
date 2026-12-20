// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'history_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class HistoryL10nAr extends HistoryL10n {
  HistoryL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get searchHint => 'ابحث في التحليلات';

  @override
  String get riskSafe => 'آمن';

  @override
  String get riskCaution => 'حذر';

  @override
  String get riskDanger => 'خطر';

  @override
  String get noResultYet => 'لا توجد نتيجة بعد';

  @override
  String get filterType => 'النوع';

  @override
  String get filterDate => 'التاريخ';

  @override
  String get contractTypeTitle => 'نوع العقد';

  @override
  String get contractEmployment => 'عمل';

  @override
  String get contractRental => 'إيجار';

  @override
  String get contractSale => 'بيع';

  @override
  String get contractService => 'خدمات';

  @override
  String get contractLoan => 'قرض';

  @override
  String get contractPartnership => 'شراكة';

  @override
  String get contractNda => 'اتفاقية عدم إفصاح';

  @override
  String get contractOther => 'أخرى';

  @override
  String get apply => 'تطبيق';

  @override
  String get clear => 'مسح';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get untitledAnalysis => 'تحليل بدون عنوان';

  @override
  String get emptyHistory => 'لا توجد تحليلات بعد';

  @override
  String get emptySearch => 'لا توجد تحليلات مطابقة';

  @override
  String get loadError => 'تعذّر تحميل السجل. حاول مرة أخرى.';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get deleteError => 'تعذّر حذف التحليل. حاول مرة أخرى.';

  @override
  String get confirmDeleteTitle => 'حذف التحليل؟';

  @override
  String get confirmDeleteMessage => 'سيؤدي هذا إلى حذف هذه المحادثة وتحليلاتها وتذكيراتها نهائيًا.';
}

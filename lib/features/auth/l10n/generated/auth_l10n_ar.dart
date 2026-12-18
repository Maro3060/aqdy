// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'auth_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AuthL10nAr extends AuthL10n {
  AuthL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get loginTitle => 'مرحبًا بعودتك';

  @override
  String get loginSubtitle => 'سجّل الدخول لمراجعة عقودك';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get loginButton => 'تسجيل الدخول';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get orDivider => 'أو المتابعة عبر';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟';

  @override
  String get goToSignUp => 'إنشاء حساب';

  @override
  String get signUpTitle => 'أنشئ حسابك';

  @override
  String get signUpSubtitle => 'افحص العقود قبل أن توقّعها';

  @override
  String get fullNameLabel => 'الاسم الكامل';

  @override
  String get genderLabel => 'النوع';

  @override
  String get genderMale => 'ذكر';

  @override
  String get genderFemale => 'أنثى';

  @override
  String get ageLabel => 'العمر';

  @override
  String get createAccountButton => 'إنشاء الحساب';

  @override
  String get signUpWithGoogle => 'التسجيل باستخدام Google';

  @override
  String get haveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get goToLogin => 'تسجيل الدخول';

  @override
  String get completeProfileTitle => 'أكمل ملفك الشخصي';

  @override
  String get completeProfileSubtitle => 'بعض التفاصيل قبل أن تبدأ';

  @override
  String get completeProfileButton => 'متابعة';

  @override
  String get errorRequired => 'هذا الحقل مطلوب';

  @override
  String get errorInvalidEmail => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get errorPasswordTooShort => 'استخدم 6 أحرف على الأقل';

  @override
  String get errorGenderRequired => 'اختر النوع';

  @override
  String get errorAgeRange => 'أدخل عمرًا بين 13 و120';

  @override
  String get errorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get errorEmailInUse => 'يوجد حساب يستخدم هذا البريد الإلكتروني بالفعل';

  @override
  String get errorWeakPassword => 'اختر كلمة مرور أقوى';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقّق من الإنترنت وحاول مرة أخرى';

  @override
  String get errorTooManyRequests => 'محاولات كثيرة جدًا. حاول لاحقًا';

  @override
  String get errorUnknown => 'حدث خطأ ما. حاول مرة أخرى';

  @override
  String get errorProfileNotSaved =>
      'تم إنشاء حسابك، لكن لم تُحفظ بياناتك. حاول مرة أخرى';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get resetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordBody =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لاختيار كلمة مرور جديدة.';

  @override
  String get sendResetLink => 'إرسال رابط إعادة التعيين';

  @override
  String get resetLinkSent =>
      'إذا كان هناك حساب بهذا البريد، فقد أرسلنا إليه رابطًا لإعادة تعيين كلمة المرور';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordHint => 'كلمة المرور الخاصة بك';

  @override
  String get newPasswordHint => '6 أحرف على الأقل';

  @override
  String get fullNameHint => 'اسمك الكامل';

  @override
  String get ageHint => 'مثال: 30';

  @override
  String get brandTagline => 'عقدي للذكاء القانوني';
}

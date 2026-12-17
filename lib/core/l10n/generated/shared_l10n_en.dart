// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'shared_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SharedL10nEn extends SharedL10n {
  SharedL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Aqdy';

  @override
  String get appBadge => 'AI';

  @override
  String get languageNameEn => 'EN';

  @override
  String get languageNameAr => 'عربي';

  @override
  String get languageSwitchTooltip => 'Switch language';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mins ago',
      one: '1 min ago',
    );
    return '$_temp0';
  }

  @override
  String timeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get sendMessageLabel => 'Send message';

  @override
  String get attachFileLabel => 'Attach file';

  @override
  String get voiceInputLabel => 'Voice input';
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'subscription_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SubscriptionL10nEn extends SubscriptionL10n {
  SubscriptionL10nEn([String locale = 'en']) : super(locale);

  @override
  String get subscriptionTitle => 'Subscription';

  @override
  String get heroTitle => 'Your plan';

  @override
  String get heroSubtitle => 'Choose the plan that fits your legal needs.';

  @override
  String get planStandard => 'Standard';

  @override
  String get planPro => 'Pro';

  @override
  String get planActive => 'Active';

  @override
  String get planMostPopular => 'Most popular';

  @override
  String get upgradeToPro => 'Upgrade to Pro';

  @override
  String get switchToStandard => 'Switch to Standard';

  @override
  String get currentPlan => 'Current plan';

  @override
  String get usageScans => 'Scans';

  @override
  String get usageExports => 'Exports';

  @override
  String get usageUnlimited => 'Unlimited';

  @override
  String usageRatio(int used, int limit) {
    return '$used / $limit';
  }

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorUnknown => 'Something went wrong. Try again';

  @override
  String get retry => 'Try again';
}

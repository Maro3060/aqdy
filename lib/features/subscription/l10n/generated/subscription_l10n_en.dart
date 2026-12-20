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
  String get planStandardSubtitle => 'Basic contract scans, standard AI speed, limited PDF exports per month';

  @override
  String get planPro => 'Pro';

  @override
  String get planProSubtitle => 'Unlimited scans, deep exploitation & legal loophole analysis, priority processing, unlimited flattened PDF exports, and advanced contract reminders';

  @override
  String get planMostPopular => 'Most popular';

  @override
  String get upgradeToPro => 'Upgrade to Pro';

  @override
  String get switchToStandard => 'Switch to Standard';

  @override
  String get currentPlan => 'Current plan';

  @override
  String get planProFeatureScans => 'Unlimited contract scans';

  @override
  String get planProFeatureAnalysis => 'Deep exploitation & legal loophole analysis';

  @override
  String get planProFeaturePriority => 'Priority processing';

  @override
  String get planProFeatureExports => 'Unlimited flattened PDF exports';

  @override
  String get planProFeatureReminders => 'Advanced contract reminders';

  @override
  String get planStandardFeatureScans => 'Basic contract scans';

  @override
  String get planStandardFeatureSpeed => 'Standard AI speed';

  @override
  String get planStandardFeatureExports => 'Limited PDF exports per month';

  @override
  String get errorNetwork => 'No connection. Check your internet and try again';

  @override
  String get errorUnknown => 'Something went wrong. Try again';

  @override
  String get retry => 'Try again';
}

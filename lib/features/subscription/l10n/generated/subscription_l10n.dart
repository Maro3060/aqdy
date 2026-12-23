import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'subscription_l10n_ar.dart';
import 'subscription_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SubscriptionL10n
/// returned by `SubscriptionL10n.of(context)`.
///
/// Applications need to include `SubscriptionL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/subscription_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SubscriptionL10n.localizationsDelegates,
///   supportedLocales: SubscriptionL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the SubscriptionL10n.supportedLocales
/// property.
abstract class SubscriptionL10n {
  SubscriptionL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SubscriptionL10n of(BuildContext context) {
    return Localizations.of<SubscriptionL10n>(context, SubscriptionL10n)!;
  }

  static const LocalizationsDelegate<SubscriptionL10n> delegate = _SubscriptionL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// Title of the subscription screen and its header.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionTitle;

  /// Hero card title on the subscription screen.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get heroTitle;

  /// Hero card subtitle on the subscription screen.
  ///
  /// In en, this message translates to:
  /// **'Choose the plan that fits your legal needs.'**
  String get heroSubtitle;

  /// Name of the Standard subscription plan.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get planStandard;

  /// Summary shown under the Standard plan name.
  ///
  /// In en, this message translates to:
  /// **'Basic contract scans, standard AI speed, limited PDF exports per month'**
  String get planStandardSubtitle;

  /// Name of the Pro subscription plan.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planPro;

  /// Summary shown under the Pro plan name.
  ///
  /// In en, this message translates to:
  /// **'Unlimited scans, deep exploitation & legal loophole analysis, priority processing, unlimited flattened PDF exports, and advanced contract reminders'**
  String get planProSubtitle;

  /// Badge on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get planMostPopular;

  /// CTA button on the Standard tier card.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro'**
  String get upgradeToPro;

  /// CTA button on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Switch to Standard'**
  String get switchToStandard;

  /// Label on the user's current plan card.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get currentPlan;

  /// First feature row on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Unlimited contract scans'**
  String get planProFeatureScans;

  /// Second feature row on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Deep exploitation & legal loophole analysis'**
  String get planProFeatureAnalysis;

  /// Third feature row on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Priority processing'**
  String get planProFeaturePriority;

  /// Fourth feature row on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Unlimited flattened PDF exports'**
  String get planProFeatureExports;

  /// Fifth feature row on the Pro tier card.
  ///
  /// In en, this message translates to:
  /// **'Advanced contract reminders'**
  String get planProFeatureReminders;

  /// First feature row on the Standard tier card.
  ///
  /// In en, this message translates to:
  /// **'Basic contract scans'**
  String get planStandardFeatureScans;

  /// Second feature row on the Standard tier card.
  ///
  /// In en, this message translates to:
  /// **'Standard AI speed'**
  String get planStandardFeatureSpeed;

  /// Third feature row on the Standard tier card.
  ///
  /// In en, this message translates to:
  /// **'Limited PDF exports per month'**
  String get planStandardFeatureExports;

  /// Error shown when a subscription request fails offline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again'**
  String get errorNetwork;

  /// Generic error shown when a subscription action fails.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again'**
  String get errorUnknown;

  /// Button that retries loading the plan after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;
}

class _SubscriptionL10nDelegate extends LocalizationsDelegate<SubscriptionL10n> {
  const _SubscriptionL10nDelegate();

  @override
  Future<SubscriptionL10n> load(Locale locale) {
    return SynchronousFuture<SubscriptionL10n>(lookupSubscriptionL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SubscriptionL10nDelegate old) => false;
}

SubscriptionL10n lookupSubscriptionL10n(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return SubscriptionL10nAr();
    case 'en': return SubscriptionL10nEn();
  }

  throw FlutterError(
    'SubscriptionL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

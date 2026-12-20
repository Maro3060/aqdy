import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'history_l10n_ar.dart';
import 'history_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of HistoryL10n
/// returned by `HistoryL10n.of(context)`.
///
/// Applications need to include `HistoryL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/history_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: HistoryL10n.localizationsDelegates,
///   supportedLocales: HistoryL10n.supportedLocales,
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
/// be consistent with the languages listed in the HistoryL10n.supportedLocales
/// property.
abstract class HistoryL10n {
  HistoryL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static HistoryL10n of(BuildContext context) {
    return Localizations.of<HistoryL10n>(context, HistoryL10n)!;
  }

  static const LocalizationsDelegate<HistoryL10n> delegate = _HistoryL10nDelegate();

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

  /// Placeholder of the history search field in the drawer.
  ///
  /// In en, this message translates to:
  /// **'Search analyses'**
  String get searchHint;

  /// Risk level label: safe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get riskSafe;

  /// Risk level label: caution.
  ///
  /// In en, this message translates to:
  /// **'Caution'**
  String get riskCaution;

  /// Risk level label: danger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get riskDanger;

  /// Grey history status line while the latest analysis is running or failed.
  ///
  /// In en, this message translates to:
  /// **'No result yet'**
  String get noResultYet;

  /// History filter chip that opens the contract type checklist.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get filterType;

  /// History filter chip that opens the date-range picker.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get filterDate;

  /// Heading of the history contract type filter sheet.
  ///
  /// In en, this message translates to:
  /// **'Contract type'**
  String get contractTypeTitle;

  /// Contract type label: employment.
  ///
  /// In en, this message translates to:
  /// **'Employment'**
  String get contractEmployment;

  /// Contract type label: rental.
  ///
  /// In en, this message translates to:
  /// **'Rental'**
  String get contractRental;

  /// Contract type label: sale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get contractSale;

  /// Contract type label: service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get contractService;

  /// Contract type label: loan.
  ///
  /// In en, this message translates to:
  /// **'Loan'**
  String get contractLoan;

  /// Contract type label: partnership.
  ///
  /// In en, this message translates to:
  /// **'Partnership'**
  String get contractPartnership;

  /// Contract type label: nda.
  ///
  /// In en, this message translates to:
  /// **'NDA'**
  String get contractNda;

  /// Contract type label: other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get contractOther;

  /// Applies the selected contract types in the history filter sheet.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// Clears the selected contract types in the history filter sheet.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Closes the delete confirmation without deleting.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Confirms deleting a history item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Fallback title for a history item whose latest analysis has no title yet.
  ///
  /// In en, this message translates to:
  /// **'Untitled analysis'**
  String get untitledAnalysis;

  /// History list empty state when there are no saved analyses.
  ///
  /// In en, this message translates to:
  /// **'No analyses yet'**
  String get emptyHistory;

  /// History list empty state when search or filters match nothing.
  ///
  /// In en, this message translates to:
  /// **'No matching analyses'**
  String get emptySearch;

  /// History list error state when the first page fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load history. Try again.'**
  String get loadError;

  /// Button that retries loading the history list.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Message shown when deleting a history item fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the analysis. Try again.'**
  String get deleteError;

  /// Title of the dialog that confirms deleting a history item.
  ///
  /// In en, this message translates to:
  /// **'Delete analysis?'**
  String get confirmDeleteTitle;

  /// Body of the dialog that confirms deleting a history item.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes this chat, its analyses and reminders.'**
  String get confirmDeleteMessage;
}

class _HistoryL10nDelegate extends LocalizationsDelegate<HistoryL10n> {
  const _HistoryL10nDelegate();

  @override
  Future<HistoryL10n> load(Locale locale) {
    return SynchronousFuture<HistoryL10n>(lookupHistoryL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_HistoryL10nDelegate old) => false;
}

HistoryL10n lookupHistoryL10n(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return HistoryL10nAr();
    case 'en': return HistoryL10nEn();
  }

  throw FlutterError(
    'HistoryL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

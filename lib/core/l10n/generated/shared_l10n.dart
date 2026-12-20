import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'shared_l10n_ar.dart';
import 'shared_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SharedL10n
/// returned by `SharedL10n.of(context)`.
///
/// Applications need to include `SharedL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/shared_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SharedL10n.localizationsDelegates,
///   supportedLocales: SharedL10n.supportedLocales,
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
/// be consistent with the languages listed in the SharedL10n.supportedLocales
/// property.
abstract class SharedL10n {
  SharedL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SharedL10n of(BuildContext context) {
    return Localizations.of<SharedL10n>(context, SharedL10n)!;
  }

  static const LocalizationsDelegate<SharedL10n> delegate = _SharedL10nDelegate();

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

  /// Brand name shown in the app header.
  ///
  /// In en, this message translates to:
  /// **'Aqdy'**
  String get appTitle;

  /// Accent word shown after the brand name in the app header.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get appBadge;

  /// Short name of English in the language switch, always written in English.
  ///
  /// In en, this message translates to:
  /// **'EN'**
  String get languageNameEn;

  /// Short name of Arabic in the language switch, always written in Arabic.
  ///
  /// In en, this message translates to:
  /// **'عربي'**
  String get languageNameAr;

  /// Accessibility label of the language switch in the app header.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get languageSwitchTooltip;

  /// Relative time for something that happened less than a minute ago.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// Relative time in minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 min ago} other{{count} mins ago}}'**
  String timeMinutesAgo(int count);

  /// Relative time in hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String timeHoursAgo(int count);

  /// Relative time in days, used up to 6 days; older dates show the date.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String timeDaysAgo(int count);

  /// Accessibility label and tooltip of the send button in the chat input bar.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessageLabel;

  /// Accessibility label and tooltip of the attach button in the chat input bar.
  ///
  /// In en, this message translates to:
  /// **'Attach file'**
  String get attachFileLabel;

  /// Accessibility label and tooltip of the microphone button in the chat input bar.
  ///
  /// In en, this message translates to:
  /// **'Voice input'**
  String get voiceInputLabel;

  /// Drawer button that clears the current chat and starts a new one.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChatLabel;

  /// Drawer title above the contract history list.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyLabel;

  /// Drawer item that opens the notifications screen.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsLabel;

  /// Drawer item that opens the Remind Me screen.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get remindMeLabel;

  /// Drawer item that opens the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsLabel;

  /// Accessibility label of the button that opens the side drawer.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get openMenuTooltip;

  /// Shown when a link points to a screen the app does not have.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist.'**
  String get routeNotFound;

  /// Banner above every screen when the phone has no internet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get connectionOffline;

  /// Banner above every screen when the internet works but the app's server does not answer.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server'**
  String get connectionServerDown;

  /// Button in the connection banner that checks again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get connectionRetry;
}

class _SharedL10nDelegate extends LocalizationsDelegate<SharedL10n> {
  const _SharedL10nDelegate();

  @override
  Future<SharedL10n> load(Locale locale) {
    return SynchronousFuture<SharedL10n>(lookupSharedL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SharedL10nDelegate old) => false;
}

SharedL10n lookupSharedL10n(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return SharedL10nAr();
    case 'en': return SharedL10nEn();
  }

  throw FlutterError(
    'SharedL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

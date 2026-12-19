import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Swiggy Stay'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Predictable hostel meals, prepaid once.'**
  String get tagline;

  /// No description provided for @navKitchens.
  ///
  /// In en, this message translates to:
  /// **'Kitchens'**
  String get navKitchens;

  /// No description provided for @navPass.
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get navPass;

  /// No description provided for @navSchedule.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get navSchedule;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @kitchenNavDashboard.
  ///
  /// In en, this message translates to:
  /// **'Orders & Menu'**
  String get kitchenNavDashboard;

  /// No description provided for @kitchenNavForecast.
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get kitchenNavForecast;

  /// No description provided for @kitchenNavEarnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get kitchenNavEarnings;

  /// No description provided for @tierAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tierAll;

  /// No description provided for @tierStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get tierStandard;

  /// No description provided for @tierHighProtein.
  ///
  /// In en, this message translates to:
  /// **'High-Protein'**
  String get tierHighProtein;

  /// No description provided for @tierHighProteinFull.
  ///
  /// In en, this message translates to:
  /// **'High-Protein Low-Carb'**
  String get tierHighProteinFull;

  /// No description provided for @voicePrompt.
  ///
  /// In en, this message translates to:
  /// **'Hey Stay'**
  String get voicePrompt;

  /// No description provided for @voiceHoldToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Hold to speak or type below'**
  String get voiceHoldToSpeak;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Meal reminders'**
  String get notifications;

  /// No description provided for @mcpDebugToggle.
  ///
  /// In en, this message translates to:
  /// **'MCP debug panel'**
  String get mcpDebugToggle;

  /// No description provided for @mcpPoweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by Swiggy MCP'**
  String get mcpPoweredBy;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Switch account / Sign out'**
  String get signOut;

  /// No description provided for @demoModeBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode'**
  String get demoModeBanner;

  /// No description provided for @creditsLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'{credits} credits left'**
  String creditsLeftLabel(String credits);

  /// No description provided for @payZeroBanner.
  ///
  /// In en, this message translates to:
  /// **'₹0 to pay now'**
  String get payZeroBanner;

  /// No description provided for @insufficientCreditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough credits for this meal'**
  String get insufficientCreditsTitle;

  /// No description provided for @proteinBoostTitle.
  ///
  /// In en, this message translates to:
  /// **'Protein Boost'**
  String get proteinBoostTitle;

  /// No description provided for @proteinBoostSubtitle.
  ///
  /// In en, this message translates to:
  /// **'+5 credits for ₹700 — valid with your current pass'**
  String get proteinBoostSubtitle;

  /// No description provided for @standardEquivalent.
  ///
  /// In en, this message translates to:
  /// **'Standard ₹150/meal'**
  String get standardEquivalent;

  /// No description provided for @highProteinEquivalent.
  ///
  /// In en, this message translates to:
  /// **'High-Protein ₹220/meal equivalent'**
  String get highProteinEquivalent;

  /// No description provided for @rolloverRule.
  ///
  /// In en, this message translates to:
  /// **'Max 2 unused credits roll over to next cycle'**
  String get rolloverRule;

  /// No description provided for @monthlyProteinTitle.
  ///
  /// In en, this message translates to:
  /// **'Protein via pass this month'**
  String get monthlyProteinTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

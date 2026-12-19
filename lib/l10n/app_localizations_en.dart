// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Swiggy Stay';

  @override
  String get tagline => 'Predictable hostel meals, prepaid once.';

  @override
  String get navKitchens => 'Kitchens';

  @override
  String get navPass => 'Pass';

  @override
  String get navSchedule => 'Planner';

  @override
  String get navOrders => 'Orders';

  @override
  String get navProfile => 'Profile';

  @override
  String get kitchenNavDashboard => 'Orders & Menu';

  @override
  String get kitchenNavForecast => 'Forecast';

  @override
  String get kitchenNavEarnings => 'Earnings';

  @override
  String get tierAll => 'All';

  @override
  String get tierStandard => 'Standard';

  @override
  String get tierHighProtein => 'High-Protein';

  @override
  String get tierHighProteinFull => 'High-Protein Low-Carb';

  @override
  String get voicePrompt => 'Hey Stay';

  @override
  String get voiceHoldToSpeak => 'Hold to speak or type below';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get notifications => 'Meal reminders';

  @override
  String get mcpDebugToggle => 'MCP debug panel';

  @override
  String get mcpPoweredBy => 'Powered by Swiggy MCP';

  @override
  String get signOut => 'Switch account / Sign out';

  @override
  String get demoModeBanner => 'Demo Mode';

  @override
  String creditsLeftLabel(String credits) {
    return '$credits credits left';
  }

  @override
  String get payZeroBanner => '₹0 to pay now';

  @override
  String get insufficientCreditsTitle => 'Not enough credits for this meal';

  @override
  String get proteinBoostTitle => 'Protein Boost';

  @override
  String get proteinBoostSubtitle =>
      '+5 credits for ₹700 — valid with your current pass';

  @override
  String get standardEquivalent => 'Standard ₹150/meal';

  @override
  String get highProteinEquivalent => 'High-Protein ₹220/meal equivalent';

  @override
  String get rolloverRule => 'Max 2 unused credits roll over to next cycle';

  @override
  String get monthlyProteinTitle => 'Protein via pass this month';
}

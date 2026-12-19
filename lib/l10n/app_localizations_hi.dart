// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'स्विगी स्टे';

  @override
  String get tagline => 'हॉस्टल के तय भोजन, एक बार प्रीपेड।';

  @override
  String get navKitchens => 'किचन';

  @override
  String get navPass => 'पास';

  @override
  String get navSchedule => 'प्लानर';

  @override
  String get navOrders => 'ऑर्डर';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get kitchenNavDashboard => 'ऑर्डर और मेनू';

  @override
  String get kitchenNavForecast => 'पूर्वानुमान';

  @override
  String get kitchenNavEarnings => 'कमाई';

  @override
  String get tierAll => 'सभी';

  @override
  String get tierStandard => 'स्टैंडर्ड';

  @override
  String get tierHighProtein => 'हाई-प्रोटीन';

  @override
  String get tierHighProteinFull => 'हाई-प्रोटीन लो-कार्ब';

  @override
  String get voicePrompt => 'हे स्टे';

  @override
  String get voiceHoldToSpeak => 'बोलने के लिए दबाकर रखें या लिखें';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get confirm => 'पुष्टि करें';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get language => 'भाषा';

  @override
  String get notifications => 'मील रिमाइंडर';

  @override
  String get mcpDebugToggle => 'MCP डीबग पैनल';

  @override
  String get mcpPoweredBy => 'Swiggy MCP द्वारा संचालित';

  @override
  String get signOut => 'अकाउंट बदलें / लॉग आउट';

  @override
  String get demoModeBanner => 'डेमो मोड';

  @override
  String creditsLeftLabel(String credits) {
    return '$credits क्रेडिट बचे हैं';
  }

  @override
  String get payZeroBanner => 'अभी ₹0 देना है';

  @override
  String get insufficientCreditsTitle =>
      'इस मील के लिए पर्याप्त क्रेडिट नहीं हैं';

  @override
  String get proteinBoostTitle => 'प्रोटीन बूस्ट';

  @override
  String get proteinBoostSubtitle =>
      '₹700 में +5 क्रेडिट — वर्तमान पास के साथ मान्य';

  @override
  String get standardEquivalent => 'स्टैंडर्ड ₹150/मील';

  @override
  String get highProteinEquivalent => 'हाई-प्रोटीन ₹220/मील समतुल्य';

  @override
  String get rolloverRule => 'अधिकतम 2 बचे हुए क्रेडिट अगले महीने जुड़ते हैं';

  @override
  String get monthlyProteinTitle => 'इस महीने पास से प्रोटीन';
}

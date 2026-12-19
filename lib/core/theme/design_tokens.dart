import 'package:flutter/material.dart';

/// Single source of truth for Swiggy Stay visual tokens.
///
/// Built on an 8pt spatial grid with Swiggy-adjacent warm orange primary,
/// warm off-white surfaces, and a deep forest-green accent reserved for
/// the High-Protein Low-Carb tier so it reads as an upgrade inside the
/// same pass rather than a separate brand.
class AppColors {
  const AppColors._();

  // Brand — warm orange family
  static const Color primary = Color(0xFFFC8019);
  static const Color primaryPressed = Color(0xFFE06908);
  static const Color primarySoftLight = Color(0xFFFFF1E4);
  static const Color primarySoftDark = Color(0xFF3A2411);

  // High-Protein Low-Carb tier accent — deep green family
  static const Color protein = Color(0xFF1B6B4A);
  static const Color proteinBright = Color(0xFF288B62);
  static const Color proteinDarkAccent = Color(0xFF56C291);
  static const Color proteinSoftLight = Color(0xFFE6F4ED);
  static const Color proteinSoftDark = Color(0xFF143326);

  // Neutrals — light
  static const Color bgLight = Color(0xFFFAF8F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFF3EFEA);
  static const Color borderLight = Color(0xFFE7E0D8);
  static const Color textPrimaryLight = Color(0xFF1F1D1A);
  static const Color textSecondaryLight = Color(0xFF665F57);
  static const Color textTertiaryLight = Color(0xFF938B82);

  // Neutrals — dark
  static const Color bgDark = Color(0xFF141311);
  static const Color surfaceDark = Color(0xFF1E1C19);
  static const Color surfaceMutedDark = Color(0xFF282521);
  static const Color borderDark = Color(0xFF37322C);
  static const Color textPrimaryDark = Color(0xFFF6F2EC);
  static const Color textSecondaryDark = Color(0xFFB8B0A6);
  static const Color textTertiaryDark = Color(0xFF837B72);

  // Semantic
  static const Color veg = Color(0xFF1B7F4B);
  static const Color nonVeg = Color(0xFFB83227);
  static const Color egg = Color(0xFFC27A10);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoftLight = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoftLight = Color(0xFFFEE4E2);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoSoftLight = Color(0xFFDBEAFE);
}

class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const double screenPadding = 16;
  static const double minTapTarget = 48;
}

class AppRadius {
  const AppRadius._();

  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius heroRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

class AppElevation {
  const AppElevation._();

  static List<BoxShadow> cardLight = [
    BoxShadow(
      color: const Color(0xFF1F1D1A).withValues(alpha: 0.05),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> cardDark = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.35),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];
}

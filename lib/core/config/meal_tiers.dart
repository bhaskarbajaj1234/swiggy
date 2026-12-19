/// Meal tier definitions and nutritional qualification thresholds.
///
/// Credits are tracked internally as integer **half-credit units** to avoid
/// floating-point rounding drift (e.g. `2` = 1.0 credit, `3` = 1.5 credits).
enum MealTier {
  standard,
  highProtein;

  String get id => switch (this) {
    MealTier.standard => 'standard',
    MealTier.highProtein => 'high_protein',
  };

  static MealTier fromId(String value) => switch (value) {
    'high_protein' || 'highProtein' => MealTier.highProtein,
    _ => MealTier.standard,
  };
}

class MealTierConfig {
  const MealTierConfig({
    required this.tier,
    required this.label,
    required this.shortLabel,
    required this.creditHalfUnits,
    required this.priceCapInr,
    required this.kitchenPayoutInr,
    required this.defaultDailyQuantityCap,
  });

  final MealTier tier;
  final String label;
  final String shortLabel;

  /// Integer half-credit units consumed per meal redemption.
  final int creditHalfUnits;

  /// Maximum menu price eligible under this pass tier.
  final int priceCapInr;

  /// Settlement payout per fulfilled meal to the cloud kitchen.
  final int kitchenPayoutInr;

  /// Default per-kitchen daily preparation cap when creating menu items.
  final int defaultDailyQuantityCap;

  double get credits => creditHalfUnits / 2.0;
}

class MealTierRules {
  const MealTierRules._();

  static const double highProteinMinGrams = 30.0;
  static const double highProteinMaxCarbsGrams = 30.0;

  static const MealTierConfig standard = MealTierConfig(
    tier: MealTier.standard,
    label: 'Standard',
    shortLabel: 'Std',
    creditHalfUnits: 2, // 1.0 credit
    priceCapInr: 150,
    kitchenPayoutInr: 125,
    defaultDailyQuantityCap: 80,
  );

  static const MealTierConfig highProtein = MealTierConfig(
    tier: MealTier.highProtein,
    label: 'High-Protein Low-Carb',
    shortLabel: 'High-Protein',
    creditHalfUnits: 3, // 1.5 credits
    priceCapInr: 220,
    kitchenPayoutInr: 185,
    defaultDailyQuantityCap: 40,
  );

  static MealTierConfig configFor(MealTier tier) => switch (tier) {
    MealTier.standard => standard,
    MealTier.highProtein => highProtein,
  };

  /// Domain invariant: a meal qualifies as High-Protein Low-Carb only when
  /// protein meets [highProteinMinGrams] AND carbs stay within
  /// [highProteinMaxCarbsGrams].
  static bool qualifiesForHighProtein({
    required double proteinGrams,
    required double carbsGrams,
  }) {
    return proteinGrams >= highProteinMinGrams &&
        carbsGrams <= highProteinMaxCarbsGrams;
  }

  /// Returns a user-facing rejection reason if the macros fail qualification,
  /// or `null` when valid.
  static String? highProteinViolation({
    required double proteinGrams,
    required double carbsGrams,
  }) {
    final issues = <String>[];
    if (proteinGrams < highProteinMinGrams) {
      issues.add(
        'protein must be at least ${highProteinMinGrams.toInt()} g '
        '(currently ${proteinGrams.toStringAsFixed(0)} g)',
      );
    }
    if (carbsGrams > highProteinMaxCarbsGrams) {
      issues.add(
        'carbs must be at most ${highProteinMaxCarbsGrams.toInt()} g '
        '(currently ${carbsGrams.toStringAsFixed(0)} g)',
      );
    }
    if (issues.isEmpty) return null;
    return 'Not eligible for High-Protein Low-Carb: ${issues.join(' and ')}.';
  }
}

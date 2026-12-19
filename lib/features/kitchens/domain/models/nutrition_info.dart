import '../../../../core/config/meal_tiers.dart';

/// Kitchen-declared nutritional macros stored in our `NutritionCatalog` overlay
/// (not assumed to come from Swiggy MCP menu responses).
class NutritionInfo {
  const NutritionInfo({
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.calories,
    required this.claimedTier,
    this.servingLabel = '1 bowl (~350g)',
    this.allergens = const [],
  });

  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final int calories;
  final MealTier claimedTier;
  final String servingLabel;
  final List<String> allergens;

  bool get meetsHighProteinThreshold => MealTierRules.qualifiesForHighProtein(
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
  );

  /// Domain-enforced tier: a kitchen cannot publish a meal as High-Protein
  /// unless its macros pass [MealTierRules.qualifiesForHighProtein].
  MealTier get effectiveTier {
    if (claimedTier == MealTier.highProtein && meetsHighProteinThreshold) {
      return MealTier.highProtein;
    }
    return MealTier.standard;
  }

  String? get validationError {
    if (claimedTier == MealTier.highProtein) {
      return MealTierRules.highProteinViolation(
        proteinGrams: proteinGrams,
        carbsGrams: carbsGrams,
      );
    }
    return null;
  }
}

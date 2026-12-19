import '../../../core/config/meal_tiers.dart';
import '../domain/models/nutrition_info.dart';

/// Separate nutrition overlay storing kitchen-declared macros per menu item.
///
/// Swiggy MCP menu responses are not assumed to carry macro fields or
/// High-Protein tier tags; `McpKitchenMapper` merges this overlay at runtime.
/// Kitchen portal edits update entries here (persisted in SQLite).
class NutritionCatalog {
  NutritionCatalog({Map<String, NutritionInfo>? initialOverrides}) {
    _entries.addAll(_seededEntries);
    if (initialOverrides != null) {
      _entries.addAll(initialOverrides);
    }
  }

  final Map<String, NutritionInfo> _entries = {};

  NutritionInfo? lookup(String itemId) => _entries[itemId];

  void upsert(String itemId, NutritionInfo info) {
    _entries[itemId] = info;
  }

  Map<String, NutritionInfo> snapshot() => Map.unmodifiable(_entries);

  static const Map<String, NutritionInfo> _seededEntries = {
    // MacroBox Kitchen — 3 High-Protein, 2 Standard
    'm_mb_1': NutritionInfo(
      proteinGrams: 42,
      carbsGrams: 18,
      fatGrams: 12,
      calories: 348,
      claimedTier: MealTier.highProtein,
      servingLabel: '360g bowl',
    ),
    'm_mb_2': NutritionInfo(
      proteinGrams: 34,
      carbsGrams: 20,
      fatGrams: 16,
      calories: 360,
      claimedTier: MealTier.highProtein,
      servingLabel: '340g box',
      allergens: ['Dairy'],
    ),
    'm_mb_3': NutritionInfo(
      proteinGrams: 32,
      carbsGrams: 14,
      fatGrams: 11,
      calories: 283,
      claimedTier: MealTier.highProtein,
      servingLabel: '310g platter',
      allergens: ['Egg'],
    ),
    'm_mb_4': NutritionInfo(
      proteinGrams: 14,
      carbsGrams: 62,
      fatGrams: 9,
      calories: 385,
      claimedTier: MealTier.standard,
      allergens: ['Dairy'],
    ),
    'm_mb_5': NutritionInfo(
      proteinGrams: 15,
      carbsGrams: 68,
      fatGrams: 8,
      calories: 404,
      claimedTier: MealTier.standard,
    ),

    // Protein Republic — 3 High-Protein, 2 Standard
    'm_pr_1': NutritionInfo(
      proteinGrams: 44,
      carbsGrams: 16,
      fatGrams: 10,
      calories: 330,
      claimedTier: MealTier.highProtein,
      servingLabel: '380g salad bowl',
      allergens: ['Dairy'],
    ),
    'm_pr_2': NutritionInfo(
      proteinGrams: 38,
      carbsGrams: 12,
      fatGrams: 15,
      calories: 335,
      claimedTier: MealTier.highProtein,
      servingLabel: '320g tray',
      allergens: ['Fish', 'Dairy'],
    ),
    'm_pr_3': NutritionInfo(
      proteinGrams: 31,
      carbsGrams: 24,
      fatGrams: 13,
      calories: 337,
      claimedTier: MealTier.highProtein,
      servingLabel: '350g bowl',
      allergens: ['Soy'],
    ),
    'm_pr_4': NutritionInfo(
      proteinGrams: 13,
      carbsGrams: 58,
      fatGrams: 16,
      calories: 428,
      claimedTier: MealTier.standard,
      allergens: ['Gluten', 'Nuts'],
    ),
    'm_pr_5': NutritionInfo(
      proteinGrams: 24,
      carbsGrams: 44,
      fatGrams: 14,
      calories: 398,
      claimedTier: MealTier.standard,
      allergens: ['Gluten'],
    ),

    // Clean Fuel Co. — 2 High-Protein, 3 Standard
    'm_cf_1': NutritionInfo(
      proteinGrams: 46,
      carbsGrams: 15,
      fatGrams: 12,
      calories: 352,
      claimedTier: MealTier.highProtein,
      servingLabel: '370g fitness box',
      allergens: ['Egg'],
    ),
    'm_cf_2': NutritionInfo(
      proteinGrams: 36,
      carbsGrams: 22,
      fatGrams: 9,
      calories: 313,
      claimedTier: MealTier.highProtein,
      servingLabel: '340g bowl',
      allergens: ['Soy'],
    ),
    'm_cf_3': NutritionInfo(
      proteinGrams: 18,
      carbsGrams: 46,
      fatGrams: 10,
      calories: 346,
      claimedTier: MealTier.standard,
      allergens: ['Egg', 'Gluten'],
    ),
    'm_cf_4': NutritionInfo(
      proteinGrams: 16,
      carbsGrams: 64,
      fatGrams: 9,
      calories: 401,
      claimedTier: MealTier.standard,
      allergens: ['Gluten'],
    ),
    'm_cf_5': NutritionInfo(
      proteinGrams: 12,
      carbsGrams: 60,
      fatGrams: 12,
      calories: 396,
      claimedTier: MealTier.standard,
      allergens: ['Gluten'],
    ),

    // Tandoor & Tiffin Co. — 2 High-Protein, 3 Standard
    'm_tt_1': NutritionInfo(
      proteinGrams: 40,
      carbsGrams: 14,
      fatGrams: 18,
      calories: 378,
      claimedTier: MealTier.highProtein,
      servingLabel: '340g platter',
      allergens: ['Dairy'],
    ),
    'm_tt_2': NutritionInfo(
      proteinGrams: 31,
      carbsGrams: 19,
      fatGrams: 17,
      calories: 353,
      claimedTier: MealTier.highProtein,
      servingLabel: '350g salad box',
      allergens: ['Dairy'],
    ),
    'm_tt_3': NutritionInfo(
      proteinGrams: 16,
      carbsGrams: 66,
      fatGrams: 17,
      calories: 481,
      claimedTier: MealTier.standard,
      allergens: ['Dairy', 'Gluten'],
    ),
    'm_tt_4': NutritionInfo(
      proteinGrams: 26,
      carbsGrams: 54,
      fatGrams: 15,
      calories: 455,
      claimedTier: MealTier.standard,
      allergens: ['Gluten'],
    ),
    'm_tt_5': NutritionInfo(
      proteinGrams: 18,
      carbsGrams: 56,
      fatGrams: 13,
      calories: 413,
      claimedTier: MealTier.standard,
      allergens: ['Egg'],
    ),

    // Millet & Bowl Lab — 2 High-Protein, 3 Standard
    'm_ml_1': NutritionInfo(
      proteinGrams: 38,
      carbsGrams: 21,
      fatGrams: 12,
      calories: 344,
      claimedTier: MealTier.highProtein,
      servingLabel: '350g bowl',
      allergens: ['Soy', 'Dairy'],
    ),
    'm_ml_2': NutritionInfo(
      proteinGrams: 30,
      carbsGrams: 26,
      fatGrams: 14,
      calories: 350,
      claimedTier: MealTier.highProtein,
      servingLabel: '330g box',
      allergens: ['Dairy'],
    ),
    'm_ml_3': NutritionInfo(
      proteinGrams: 11,
      carbsGrams: 58,
      fatGrams: 6,
      calories: 330,
      claimedTier: MealTier.standard,
    ),
    'm_ml_4': NutritionInfo(
      proteinGrams: 14,
      carbsGrams: 55,
      fatGrams: 11,
      calories: 375,
      claimedTier: MealTier.standard,
      allergens: ['Nuts'],
    ),
    'm_ml_5': NutritionInfo(
      proteinGrams: 13,
      carbsGrams: 57,
      fatGrams: 8,
      calories: 352,
      claimedTier: MealTier.standard,
      allergens: ['Gluten'],
    ),

    // Gharana Home Meals — Standard only
    'm_gh_1': NutritionInfo(
      proteinGrams: 15,
      carbsGrams: 64,
      fatGrams: 11,
      calories: 415,
      claimedTier: MealTier.standard,
      allergens: ['Gluten', 'Dairy'],
    ),
    'm_gh_2': NutritionInfo(
      proteinGrams: 11,
      carbsGrams: 62,
      fatGrams: 14,
      calories: 418,
      claimedTier: MealTier.standard,
      allergens: ['Gluten', 'Dairy'],
    ),
    'm_gh_3': NutritionInfo(
      proteinGrams: 19,
      carbsGrams: 48,
      fatGrams: 16,
      calories: 412,
      claimedTier: MealTier.standard,
      allergens: ['Dairy', 'Gluten'],
    ),
    'm_gh_4': NutritionInfo(
      proteinGrams: 12,
      carbsGrams: 66,
      fatGrams: 10,
      calories: 402,
      claimedTier: MealTier.standard,
    ),

    // South Spice Route — Standard only
    'm_ss_1': NutritionInfo(
      proteinGrams: 10,
      carbsGrams: 60,
      fatGrams: 13,
      calories: 397,
      claimedTier: MealTier.standard,
      allergens: ['Dairy'],
    ),
    'm_ss_2': NutritionInfo(
      proteinGrams: 9,
      carbsGrams: 58,
      fatGrams: 12,
      calories: 376,
      claimedTier: MealTier.standard,
    ),
    'm_ss_3': NutritionInfo(
      proteinGrams: 10,
      carbsGrams: 56,
      fatGrams: 9,
      calories: 345,
      claimedTier: MealTier.standard,
      allergens: ['Dairy'],
    ),
    'm_ss_4': NutritionInfo(
      proteinGrams: 9,
      carbsGrams: 61,
      fatGrams: 10,
      calories: 370,
      claimedTier: MealTier.standard,
      allergens: ['Peanuts'],
    ),

    // Curry Craft Express — Standard only
    'm_cc_1': NutritionInfo(
      proteinGrams: 12,
      carbsGrams: 70,
      fatGrams: 15,
      calories: 463,
      claimedTier: MealTier.standard,
      allergens: ['Dairy'],
    ),
    'm_cc_2': NutritionInfo(
      proteinGrams: 24,
      carbsGrams: 64,
      fatGrams: 16,
      calories: 496,
      claimedTier: MealTier.standard,
      allergens: ['Dairy'],
    ),
    'm_cc_3': NutritionInfo(
      proteinGrams: 27,
      carbsGrams: 46,
      fatGrams: 19,
      calories: 463,
      claimedTier: MealTier.standard,
      allergens: ['Dairy', 'Gluten', 'Nuts'],
    ),
    'm_cc_4': NutritionInfo(
      proteinGrams: 18,
      carbsGrams: 56,
      fatGrams: 14,
      calories: 422,
      claimedTier: MealTier.standard,
      allergens: ['Egg'],
    ),
    'm_cc_5': NutritionInfo(
      proteinGrams: 17,
      carbsGrams: 58,
      fatGrams: 18,
      calories: 462,
      claimedTier: MealTier.standard,
      allergens: ['Dairy', 'Nuts'],
    ),
  };
}

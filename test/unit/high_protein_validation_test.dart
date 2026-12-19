import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/features/kitchens/data/nutrition_catalog.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/nutrition_info.dart';

void main() {
  group('High-Protein Low-Carb threshold validation', () {
    test('accepts boundary values protein=30g carbs=30g', () {
      const info = NutritionInfo(
        proteinGrams: 30,
        carbsGrams: 30,
        fatGrams: 10,
        calories: 330,
        claimedTier: MealTier.highProtein,
      );
      expect(info.meetsHighProteinThreshold, isTrue);
      expect(info.effectiveTier, MealTier.highProtein);
      expect(info.validationError, isNull);
    });

    test('demotes and rejects item failing protein >= 30g', () {
      const info = NutritionInfo(
        proteinGrams: 27,
        carbsGrams: 20,
        fatGrams: 10,
        calories: 278,
        claimedTier: MealTier.highProtein,
      );
      expect(info.meetsHighProteinThreshold, isFalse);
      expect(info.effectiveTier, MealTier.standard);
      expect(info.validationError, contains('at least 30 g'));
    });

    test('demotes and rejects item failing carbs <= 30g', () {
      const info = NutritionInfo(
        proteinGrams: 35,
        carbsGrams: 42,
        fatGrams: 9,
        calories: 389,
        claimedTier: MealTier.highProtein,
      );
      expect(info.meetsHighProteinThreshold, isFalse);
      expect(info.effectiveTier, MealTier.standard);
      expect(info.validationError, contains('at most 30 g'));
    });

    test(
      'seeded NutritionCatalog has at least 2 high-protein items in 5 kitchens',
      () {
        final catalog = NutritionCatalog().snapshot();
        final prefixes = ['m_mb_', 'm_pr_', 'm_cf_', 'm_tt_', 'm_ml_'];
        for (final prefix in prefixes) {
          final count = catalog.entries
              .where(
                (e) =>
                    e.key.startsWith(prefix) &&
                    e.value.effectiveTier == MealTier.highProtein,
              )
              .length;
          expect(count, greaterThanOrEqualTo(2), reason: 'prefix $prefix');
        }
      },
    );
  });
}

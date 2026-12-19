import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/core/mcp/mcp_dtos.dart';
import 'package:swiggy_stay/features/auth/domain/models/user_profile.dart';
import 'package:swiggy_stay/features/kitchens/data/mcp_kitchen_mapper.dart';
import 'package:swiggy_stay/features/kitchens/data/nutrition_catalog.dart';

void main() {
  test('merges NutritionCatalog overlay onto MCP menu item DTO', () {
    final mapper = McpKitchenMapper(nutritionCatalog: NutritionCatalog());
    const dto = McpMenuItemDto(
      id: 'm_mb_1',
      kitchenId: 'k_macrobox',
      name: 'Herb Grilled Chicken Bowl',
      description: 'Char-grilled chicken with greens.',
      priceInr: 220,
      dietaryTag: 'non_veg',
      category: 'Bowls',
      isAvailable: true,
    );

    final mapped = mapper.mapMenuItem(dto, kitchenName: 'MacroBox Kitchen');
    expect(mapped.dietaryTag, DietaryPreference.nonVeg);
    expect(mapped.tier, MealTier.highProtein);
    expect(mapped.creditHalfUnits, 3); // 1.5 credits
    expect(mapped.nutrition, isNotNull);
    expect(mapped.nutrition!.proteinGrams, 42);
    expect(mapped.nutrition!.carbsGrams, 18);
  });

  test(
    'standard item without high-protein macros stays Standard (1 credit)',
    () {
      final mapper = McpKitchenMapper(nutritionCatalog: NutritionCatalog());
      const dto = McpMenuItemDto(
        id: 'm_gh_1',
        kitchenId: 'k_gharana',
        name: 'Daily Comfort Veg Thali',
        description: 'Dal tadka, sabzi, phulkas.',
        priceInr: 135,
        dietaryTag: 'veg',
        category: 'Thalis',
        isAvailable: true,
      );

      final mapped = mapper.mapMenuItem(dto, kitchenName: 'Gharana Home Meals');
      expect(mapped.tier, MealTier.standard);
      expect(mapped.creditHalfUnits, 2);
    },
  );
}

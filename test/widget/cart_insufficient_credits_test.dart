import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/core/theme/app_theme.dart';
import 'package:swiggy_stay/features/auth/domain/models/user_profile.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/kitchen.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/nutrition_info.dart';
import 'package:swiggy_stay/features/kitchens/presentation/kitchens_controller.dart';
import 'package:swiggy_stay/features/meal_pass/domain/models/meal_pass.dart';
import 'package:swiggy_stay/features/meal_pass/presentation/pass_controller.dart';
import 'package:swiggy_stay/features/orders/presentation/cart_controller.dart';
import 'package:swiggy_stay/features/orders/presentation/cart_screen.dart';

class _LowCreditPassController extends PassController {
  @override
  Future<PassState> build() async => PassState(
    pass: MealPass(
      id: 'p1',
      userId: 'u1',
      planId: 'starter',
      planName: 'Starter',
      totalHalfUnits: 20,
      remainingHalfUnits:
          2, // 1.0 credit (can afford Standard, NOT High-Protein)
      reservedHalfUnits: 0,
      validFrom: DateTime(2026, 12, 1),
      validUntil: DateTime(2026, 12, 31),
      renewalDate: DateTime(2026, 12, 31),
    ),
  );
}

void main() {
  testWidgets(
    'CartScreen blocks High-Protein when 1 credit left and suggests fallback + boost',
    (tester) async {
      const hpMeal = MenuItem(
        id: 'm_mb_1',
        kitchenId: 'k_macrobox',
        kitchenName: 'MacroBox Kitchen',
        name: 'Herb Grilled Chicken Bowl',
        description: 'Char-grilled chicken bowl',
        priceInr: 220,
        dietaryTag: DietaryPreference.nonVeg,
        category: 'Bowls',
        isAvailable: true,
        availableQty: 20,
        nutrition: NutritionInfo(
          proteinGrams: 42,
          carbsGrams: 18,
          fatGrams: 12,
          calories: 348,
          claimedTier: MealTier.highProtein,
        ),
      );
      const stdFallback = MenuItem(
        id: 'm_mb_4',
        kitchenId: 'k_macrobox',
        kitchenName: 'MacroBox Kitchen',
        name: 'Homestyle Dal Khichdi Bowl',
        description: 'Comfort khichdi',
        priceInr: 145,
        dietaryTag: DietaryPreference.veg,
        category: 'Comfort Meals',
        isAvailable: true,
        availableQty: 30,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            selectedCartItemProvider.overrideWith((ref) => hpMeal),
            passControllerProvider.overrideWith(_LowCreditPassController.new),
            standardFallbackMealProvider.overrideWith(
              (ref) async => stdFallback,
            ),
          ],
          child: MaterialApp(theme: AppTheme.light(), home: const CartScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Not enough credits for High-Protein meal'),
        findsOneWidget,
      );
      expect(
        find.text('Switch to Homestyle Dal Khichdi Bowl (1 credit)'),
        findsOneWidget,
      );
      expect(find.textContaining('Protein Boost'), findsOneWidget);
    },
  );
}

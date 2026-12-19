import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/core/config/plans.dart';
import 'package:swiggy_stay/core/errors/result.dart';
import 'package:swiggy_stay/features/auth/domain/models/user_profile.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/kitchen.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/nutrition_info.dart';
import 'package:swiggy_stay/features/meal_pass/domain/models/meal_pass.dart';
import 'package:swiggy_stay/features/meal_pass/domain/repositories/pass_repository.dart';
import 'package:swiggy_stay/features/meal_pass/domain/services/pass_redemption_service.dart';
import 'package:swiggy_stay/features/schedule/domain/models/scheduled_meal.dart';
import 'package:swiggy_stay/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:swiggy_stay/features/schedule/domain/services/schedule_service.dart';

class _MemPassRepo implements PassRepository {
  MealPass? pass;
  @override
  Future<Result<MealPass?>> getActivePass(String userId) async => Success(pass);
  @override
  Future<Result<MealPass>> savePass(MealPass p) async => Success(pass = p);
  @override
  Future<Result<List<PassTransaction>>> getTransactions(String passId) async =>
      const Success([]);
  @override
  Future<Result<void>> addTransaction(PassTransaction transaction) async =>
      const Success(null);
}

class _MemScheduleRepo implements ScheduleRepository {
  final Map<String, ScheduledMeal> store = {};
  @override
  Future<Result<List<ScheduledMeal>>> getScheduledMeals(String userId) async =>
      Success(store.values.toList());
  @override
  Future<Result<ScheduledMeal>> upsertScheduledMeal(ScheduledMeal meal) async {
    store[meal.id] = meal;
    return Success(meal);
  }

  @override
  Future<Result<void>> deleteScheduledMeal(String id) async {
    store.remove(id);
    return const Success(null);
  }
}

void main() {
  test(
    'reserves 1.5 credits for high-protein slot and releases on skip',
    () async {
      final passRepo = _MemPassRepo();
      final passService = PassRedemptionService(
        repository: passRepo,
        clock: () => DateTime(2026, 12, 19),
      );
      await passService.purchasePlan(
        userId: 'u1',
        plan: PassCatalog.findById('starter'),
      );

      final scheduleRepo = _MemScheduleRepo();
      final scheduleService = ScheduleService(
        repository: scheduleRepo,
        passService: passService,
      );

      const hpItem = MenuItem(
        id: 'm_mb_1',
        kitchenId: 'k_macrobox',
        kitchenName: 'MacroBox Kitchen',
        name: 'Herb Grilled Chicken Bowl',
        description: 'Grilled chicken & broccoli',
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

      final scheduled = await scheduleService.scheduleMeal(
        userId: 'u1',
        scheduledAt: DateTime(2026, 12, 20, 20),
        slot: MealSlotType.dinner,
        item: hpItem,
      );
      expect(scheduled.isSuccess, isTrue);
      expect(passRepo.pass!.reservedHalfUnits, 3);
      expect(passRepo.pass!.availableHalfUnits, 17);

      final summary = scheduleService.computeWeeklySummary([
        scheduled.dataOrNull!,
      ]);
      expect(summary.highProteinMealsCount, 1);
      expect(summary.totalProteinGrams, 42);
      expect(summary.displayLine, contains('1 high-protein meal planned'));

      final skipped = await scheduleService.skipMeal(
        userId: 'u1',
        meal: scheduled.dataOrNull!,
      );
      expect(skipped.dataOrNull!.status, ScheduledMealStatus.skipped);
      expect(passRepo.pass!.reservedHalfUnits, 0);
      expect(passRepo.pass!.availableHalfUnits, 20);
    },
  );
}

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/formatters.dart';
import '../../../kitchens/domain/models/kitchen.dart';
import '../../../meal_pass/domain/services/pass_redemption_service.dart';
import '../models/scheduled_meal.dart';
import '../repositories/schedule_repository.dart';
import 'notification_service.dart';

class WeeklyProteinSummary {
  const WeeklyProteinSummary({
    required this.highProteinMealsCount,
    required this.totalProteinGrams,
    required this.totalMealsPlanned,
  });

  final int highProteinMealsCount;
  final double totalProteinGrams;
  final int totalMealsPlanned;

  String get displayLine {
    if (highProteinMealsCount == 0) {
      return '$totalMealsPlanned meals planned — about '
          '${totalProteinGrams.round()} g protein across the week';
    }
    final mealWord = highProteinMealsCount == 1 ? 'meal' : 'meals';
    return '$highProteinMealsCount high-protein $mealWord planned, about '
        '${totalProteinGrams.round()} g protein from these meals';
  }
}

/// Manages weekly meal planning with credit reservation at schedule time
/// and automatic credit release when a meal is skipped.
class ScheduleService {
  ScheduleService({
    required this.repository,
    required this.passService,
    this.notifications,
  });

  final ScheduleRepository repository;
  final PassRedemptionService passService;
  final NotificationService? notifications;

  Future<Result<ScheduledMeal>> scheduleMeal({
    required String userId,
    required DateTime scheduledAt,
    required MealSlotType slot,
    required MenuItem item,
  }) async {
    final scheduleId = 'sch_${DateTime.now().microsecondsSinceEpoch}';
    final cost = MealTierRules.configFor(item.tier).creditHalfUnits;

    final reserveRes = await passService.reserveForSchedule(
      userId: userId,
      tier: item.tier,
      description: '${slot.label} · ${item.name}',
      scheduleId: scheduleId,
    );
    if (reserveRes.isError) return Err(reserveRes.failureOrNull!);

    final meal = ScheduledMeal(
      id: scheduleId,
      userId: userId,
      dateKey: Formatters.dateKey(scheduledAt),
      slot: slot,
      scheduledAt: scheduledAt,
      kitchenId: item.kitchenId,
      kitchenName: item.kitchenName,
      itemId: item.id,
      itemName: item.name,
      tier: item.tier,
      reservedHalfUnits: cost,
      proteinGrams: item.nutrition?.proteinGrams ?? 0,
      status: ScheduledMealStatus.scheduled,
    );

    final saveRes = await repository.upsertScheduledMeal(meal);
    if (saveRes.isError) {
      await passService.releaseReservation(
        userId: userId,
        reservedHalfUnits: cost,
        tier: item.tier,
        description: '${slot.label} rollback',
        scheduleId: scheduleId,
      );
      return saveRes;
    }

    await notifications?.scheduleEveningReminder(meal);
    return Success(meal);
  }

  Future<Result<ScheduledMeal>> skipMeal({
    required String userId,
    required ScheduledMeal meal,
  }) async {
    if (meal.status == ScheduledMealStatus.skipped ||
        meal.status == ScheduledMealStatus.placed) {
      return Success(meal);
    }

    if (meal.status == ScheduledMealStatus.scheduled ||
        meal.status == ScheduledMealStatus.paused) {
      final releaseRes = await passService.releaseReservation(
        userId: userId,
        reservedHalfUnits: meal.reservedHalfUnits,
        tier: meal.tier,
        description: '${meal.slot.label} · ${meal.itemName} (skipped)',
        scheduleId: meal.id,
      );
      if (releaseRes.isError) return Err(releaseRes.failureOrNull!);
    }

    final updated = meal.copyWith(status: ScheduledMealStatus.skipped);
    await notifications?.cancelReminder(meal.id);
    return repository.upsertScheduledMeal(updated);
  }

  Future<Result<ScheduledMeal>> togglePauseMeal({
    required ScheduledMeal meal,
  }) async {
    if (meal.status == ScheduledMealStatus.skipped ||
        meal.status == ScheduledMealStatus.placed) {
      return Success(meal);
    }
    final next = meal.status == ScheduledMealStatus.paused
        ? ScheduledMealStatus.scheduled
        : ScheduledMealStatus.paused;
    return repository.upsertScheduledMeal(meal.copyWith(status: next));
  }

  Future<Result<ScheduledMeal>> replaceMealItem({
    required String userId,
    required ScheduledMeal existing,
    required MenuItem newItem,
  }) async {
    final newCost = MealTierRules.configFor(newItem.tier).creditHalfUnits;
    if (newCost != existing.reservedHalfUnits &&
        existing.status != ScheduledMealStatus.skipped) {
      // Release old reservation and reserve new tier cost atomically enough for prototype.
      await passService.releaseReservation(
        userId: userId,
        reservedHalfUnits: existing.reservedHalfUnits,
        tier: existing.tier,
        description: 'Swap out ${existing.itemName}',
        scheduleId: existing.id,
      );
      final reserveRes = await passService.reserveForSchedule(
        userId: userId,
        tier: newItem.tier,
        description: 'Swap in ${newItem.name}',
        scheduleId: existing.id,
      );
      if (reserveRes.isError) {
        await passService.reserveForSchedule(
          userId: userId,
          tier: existing.tier,
          description: 'Restore ${existing.itemName}',
          scheduleId: existing.id,
        );
        return Err(reserveRes.failureOrNull!);
      }
    }

    final updated = existing.copyWith(
      kitchenId: newItem.kitchenId,
      kitchenName: newItem.kitchenName,
      itemId: newItem.id,
      itemName: newItem.name,
      tier: newItem.tier,
      reservedHalfUnits: newCost,
      proteinGrams: newItem.nutrition?.proteinGrams ?? 0,
      status: ScheduledMealStatus.scheduled,
    );
    return repository.upsertScheduledMeal(updated);
  }

  WeeklyProteinSummary computeWeeklySummary(List<ScheduledMeal> meals) {
    final active = meals.where(
      (m) => m.status == ScheduledMealStatus.scheduled,
    );
    final hpMeals = active
        .where((m) => m.tier == MealTier.highProtein)
        .toList();
    final totalProtein = hpMeals.fold<double>(
      0,
      (sum, m) => sum + m.proteinGrams,
    );
    final allProtein = active.fold<double>(0, (sum, m) => sum + m.proteinGrams);
    return WeeklyProteinSummary(
      highProteinMealsCount: hpMeals.length,
      totalProteinGrams: hpMeals.isNotEmpty ? totalProtein : allProtein,
      totalMealsPlanned: active.length,
    );
  }
}

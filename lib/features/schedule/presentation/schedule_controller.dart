import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/persistence/seed_data.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../meal_pass/presentation/pass_controller.dart';
import '../domain/models/scheduled_meal.dart';
import '../domain/services/schedule_service.dart';

class ScheduleState {
  const ScheduleState({required this.meals, required this.summary});

  final List<ScheduledMeal> meals;
  final WeeklyProteinSummary summary;
}

class ScheduleController extends AsyncNotifier<ScheduleState> {
  String get _userId =>
      ref.read(authControllerProvider).valueOrNull?.id ?? SeedData.demoUserId;

  @override
  Future<ScheduleState> build() async {
    final userId =
        ref.watch(authControllerProvider).valueOrNull?.id ??
        SeedData.demoUserId;
    final res = await ref
        .read(scheduleRepositoryProvider)
        .getScheduledMeals(userId);
    final meals = res.dataOrNull ?? const [];
    final summary = ref
        .read(scheduleServiceProvider)
        .computeWeeklySummary(meals);
    return ScheduleState(meals: meals, summary: summary);
  }

  Future<Result<ScheduledMeal>> assignSlot({
    required DateTime scheduledAt,
    required MealSlotType slot,
    required MenuItem item,
  }) async {
    final res = await ref
        .read(scheduleServiceProvider)
        .scheduleMeal(
          userId: _userId,
          scheduledAt: scheduledAt,
          slot: slot,
          item: item,
        );
    if (res.isSuccess) {
      await ref.read(passControllerProvider.notifier).refresh();
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<ScheduledMeal>> skip(ScheduledMeal meal) async {
    final res = await ref
        .read(scheduleServiceProvider)
        .skipMeal(userId: _userId, meal: meal);
    if (res.isSuccess) {
      await ref.read(passControllerProvider.notifier).refresh();
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<ScheduledMeal>> togglePause(ScheduledMeal meal) async {
    final res = await ref
        .read(scheduleServiceProvider)
        .togglePauseMeal(meal: meal);
    if (res.isSuccess) {
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<ScheduledMeal>> swapItem(
    ScheduledMeal existing,
    MenuItem newItem,
  ) async {
    final res = await ref
        .read(scheduleServiceProvider)
        .replaceMealItem(userId: _userId, existing: existing, newItem: newItem);
    if (res.isSuccess) {
      await ref.read(passControllerProvider.notifier).refresh();
      ref.invalidateSelf();
      await future;
    }
    return res;
  }
}

final scheduleControllerProvider =
    AsyncNotifierProvider<ScheduleController, ScheduleState>(
      ScheduleController.new,
    );

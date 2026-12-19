import '../../../../core/errors/result.dart';
import '../models/scheduled_meal.dart';

abstract interface class ScheduleRepository {
  Future<Result<List<ScheduledMeal>>> getScheduledMeals(String userId);
  Future<Result<ScheduledMeal>> upsertScheduledMeal(ScheduledMeal meal);
  Future<Result<void>> deleteScheduledMeal(String id);
}

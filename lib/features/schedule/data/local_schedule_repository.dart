import 'package:sqflite/sqflite.dart';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/persistence/app_database.dart';
import '../domain/models/scheduled_meal.dart';
import '../domain/repositories/schedule_repository.dart';

class LocalScheduleRepository implements ScheduleRepository {
  const LocalScheduleRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Result<List<ScheduledMeal>>> getScheduledMeals(String userId) async {
    try {
      final rows = await _database.db.query(
        'scheduled_meals',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'scheduled_at ASC',
      );
      return Success(rows.map(_fromRow).toList());
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to load scheduled meals.', cause: e),
      );
    }
  }

  @override
  Future<Result<ScheduledMeal>> upsertScheduledMeal(ScheduledMeal meal) async {
    try {
      await _database.db.insert('scheduled_meals', {
        'id': meal.id,
        'user_id': meal.userId,
        'date_key': meal.dateKey,
        'slot': meal.slot.code,
        'scheduled_at': meal.scheduledAt.toIso8601String(),
        'kitchen_id': meal.kitchenId,
        'kitchen_name': meal.kitchenName,
        'item_id': meal.itemId,
        'item_name': meal.itemName,
        'tier': meal.tier.id,
        'reserved_half_units': meal.reservedHalfUnits,
        'protein_grams': meal.proteinGrams,
        'status': meal.status.name,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return Success(meal);
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to save scheduled meal.', cause: e),
      );
    }
  }

  @override
  Future<Result<void>> deleteScheduledMeal(String id) async {
    try {
      await _database.db.delete(
        'scheduled_meals',
        where: 'id = ?',
        whereArgs: [id],
      );
      return const Success(null);
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to delete scheduled meal.', cause: e),
      );
    }
  }

  ScheduledMeal _fromRow(Map<String, Object?> r) => ScheduledMeal(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    dateKey: r['date_key'] as String,
    slot: MealSlotType.fromCode(r['slot'] as String),
    scheduledAt: DateTime.parse(r['scheduled_at'] as String),
    kitchenId: r['kitchen_id'] as String,
    kitchenName: r['kitchen_name'] as String,
    itemId: r['item_id'] as String,
    itemName: r['item_name'] as String,
    tier: MealTier.fromId(r['tier'] as String),
    reservedHalfUnits: r['reserved_half_units'] as int,
    proteinGrams: (r['protein_grams'] as num).toDouble(),
    status: ScheduledMealStatus.fromCode(r['status'] as String),
  );
}

import 'package:sqflite/sqflite.dart';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/persistence/app_database.dart';
import '../domain/models/meal_pass.dart';
import '../domain/repositories/pass_repository.dart';

class LocalPassRepository implements PassRepository {
  const LocalPassRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Result<MealPass?>> getActivePass(String userId) async {
    try {
      final rows = await _database.db.query(
        'meal_pass',
        where: 'user_id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      if (rows.isEmpty) return const Success(null);
      final r = rows.first;
      return Success(
        MealPass(
          id: r['id'] as String,
          userId: r['user_id'] as String,
          planId: r['plan_id'] as String,
          planName: r['plan_name'] as String,
          totalHalfUnits: r['total_half_units'] as int,
          remainingHalfUnits: r['remaining_half_units'] as int,
          reservedHalfUnits: r['reserved_half_units'] as int,
          validFrom: DateTime.parse(r['valid_from'] as String),
          validUntil: DateTime.parse(r['valid_until'] as String),
          renewalDate: DateTime.parse(r['renewal_date'] as String),
          rolloverHalfUnits: r['rollover_half_units'] as int,
          isPaused: (r['is_paused'] as int) == 1,
          pauseUntil: r['pause_until'] == null
              ? null
              : DateTime.parse(r['pause_until'] as String),
        ),
      );
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to load meal pass.', cause: e),
      );
    }
  }

  @override
  Future<Result<MealPass>> savePass(MealPass pass) async {
    try {
      await _database.db.insert('meal_pass', {
        'id': pass.id,
        'user_id': pass.userId,
        'plan_id': pass.planId,
        'plan_name': pass.planName,
        'total_half_units': pass.totalHalfUnits,
        'remaining_half_units': pass.remainingHalfUnits,
        'reserved_half_units': pass.reservedHalfUnits,
        'valid_from': pass.validFrom.toIso8601String(),
        'valid_until': pass.validUntil.toIso8601String(),
        'renewal_date': pass.renewalDate.toIso8601String(),
        'rollover_half_units': pass.rolloverHalfUnits,
        'is_paused': pass.isPaused ? 1 : 0,
        'pause_until': pass.pauseUntil?.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return Success(pass);
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to save meal pass.', cause: e),
      );
    }
  }

  @override
  Future<Result<List<PassTransaction>>> getTransactions(String passId) async {
    try {
      final rows = await _database.db.query(
        'pass_transactions',
        where: 'pass_id = ?',
        whereArgs: [passId],
        orderBy: 'created_at DESC',
      );
      return Success(
        rows
            .map(
              (r) => PassTransaction(
                id: r['id'] as String,
                passId: r['pass_id'] as String,
                type: PassTransactionType.values.firstWhere(
                  (t) => t.name == r['type'],
                  orElse: () => PassTransactionType.redemption,
                ),
                deltaHalfUnits: r['delta_half_units'] as int,
                description: r['description'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                mealTier: r['meal_tier'] == null
                    ? null
                    : MealTier.fromId(r['meal_tier'] as String),
                referenceId: r['reference_id'] as String?,
              ),
            )
            .toList(),
      );
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to load pass transactions.', cause: e),
      );
    }
  }

  @override
  Future<Result<void>> addTransaction(PassTransaction transaction) async {
    try {
      await _database.db.insert('pass_transactions', {
        'id': transaction.id,
        'pass_id': transaction.passId,
        'type': transaction.type.name,
        'delta_half_units': transaction.deltaHalfUnits,
        'description': transaction.description,
        'created_at': transaction.createdAt.toIso8601String(),
        'meal_tier': transaction.mealTier?.id,
        'reference_id': transaction.referenceId,
      });
      return const Success(null);
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to record pass transaction.', cause: e),
      );
    }
  }
}

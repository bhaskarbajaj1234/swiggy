import 'dart:math';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/config/plans.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/formatters.dart';
import '../models/meal_pass.dart';
import '../repositories/pass_repository.dart';

/// Pure domain service encapsulating all Meal Pass wallet and credit math.
///
/// Credits are stored in integer **half-credit units** so subtracting 1.5
/// credits (`3` half-units) never produces floating-point drift. Swiggy MCP
/// handles discovery, menu, cart, and order placement; this service handles
/// pass balance, reservation, release, rollover, and Protein Boost top-ups.
class PassRedemptionService {
  PassRedemptionService({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final PassRepository repository;
  final DateTime Function() _clock;
  int _txSeq = 0;

  String _nextTxId() {
    _txSeq++;
    return 'tx_${_clock().microsecondsSinceEpoch}_$_txSeq';
  }

  Future<Result<MealPass>> purchasePlan({
    required String userId,
    required PassPlan plan,
  }) async {
    final now = _clock();
    final existingRes = await repository.getActivePass(userId);
    final existing = existingRes.dataOrNull;

    final rolloverHalfUnits = existing == null
        ? 0
        : min(existing.availableHalfUnits, PassCatalog.maxRolloverHalfUnits);

    final totalHalfUnits = plan.creditHalfUnits + rolloverHalfUnits;
    final pass = MealPass(
      id: existing?.id ?? 'pass_$userId',
      userId: userId,
      planId: plan.id,
      planName: plan.name,
      totalHalfUnits: totalHalfUnits,
      remainingHalfUnits: totalHalfUnits,
      reservedHalfUnits: existing?.reservedHalfUnits ?? 0,
      validFrom: now,
      validUntil: now.add(Duration(days: plan.validityDays)),
      renewalDate: now.add(Duration(days: plan.validityDays)),
      rolloverHalfUnits: rolloverHalfUnits,
    );

    final saved = await repository.savePass(pass);
    if (saved.isError) return saved;

    await repository.addTransaction(
      PassTransaction(
        id: _nextTxId(),
        passId: pass.id,
        type: PassTransactionType.purchase,
        deltaHalfUnits: plan.creditHalfUnits,
        description:
            '${plan.name} pass (${plan.baseMeals} meals, '
            '${Formatters.inr(plan.priceInr)})',
        createdAt: now,
        referenceId: plan.id,
      ),
    );

    if (rolloverHalfUnits > 0) {
      await repository.addTransaction(
        PassTransaction(
          id: _nextTxId(),
          passId: pass.id,
          type: PassTransactionType.rollover,
          deltaHalfUnits: rolloverHalfUnits,
          description:
              'Rollover from previous cycle (${Formatters.creditsWord(rolloverHalfUnits)})',
          createdAt: now.add(const Duration(milliseconds: 1)),
        ),
      );
    }

    return Success(pass);
  }

  Future<Result<MealPass>> buyProteinBoost({
    required String userId,
    ProteinBoostPack pack = PassCatalog.proteinBoost,
  }) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(
        NotFoundFailure(message: 'Activate a Meal Pass before adding a boost.'),
      );
    }

    final updated = pass.copyWith(
      totalHalfUnits: pass.totalHalfUnits + pack.creditHalfUnits,
      remainingHalfUnits: pass.remainingHalfUnits + pack.creditHalfUnits,
    );
    final saved = await repository.savePass(updated);
    if (saved.isError) return saved;

    await repository.addTransaction(
      PassTransaction(
        id: _nextTxId(),
        passId: pass.id,
        type: PassTransactionType.boost,
        deltaHalfUnits: pack.creditHalfUnits,
        description:
            '${pack.name} (+${pack.bonusCredits} credits, ${Formatters.inr(pack.priceInr)})',
        createdAt: _clock(),
        referenceId: pack.id,
      ),
    );

    return Success(updated);
  }

  /// Validates balance and deducts tier credit cost for an instant meal order.
  Future<Result<MealPass>> redeemMeal({
    required String userId,
    required MealTier tier,
    required String itemName,
    required String orderReferenceId,
    bool consumeReservation = false,
  }) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(
        NotFoundFailure(
          message: 'No active Meal Pass found. Pick a plan first.',
        ),
      );
    }
    if (pass.isPaused) {
      return const Err(
        ValidationFailure(
          message: 'Your pass is paused. Resume it to redeem a meal.',
        ),
      );
    }
    if (_clock().isAfter(pass.validUntil)) {
      return const Err(
        ValidationFailure(
          message: 'Your Meal Pass has expired. Renew to continue ordering.',
        ),
      );
    }

    final cost = MealTierRules.configFor(tier).creditHalfUnits;
    final pool = consumeReservation
        ? pass.remainingHalfUnits
        : pass.availableHalfUnits;

    if (pool < cost) {
      return Err(
        InsufficientCreditsFailure(
          message:
              'Need ${Formatters.creditsWord(cost)} for this '
              '${MealTierRules.configFor(tier).label} meal, '
              'but only ${Formatters.creditsWord(pool)} available.',
          requiredHalfUnits: cost,
          availableHalfUnits: pool,
          canAffordStandard: pool >= MealTierRules.standard.creditHalfUnits,
        ),
      );
    }

    final updated = pass.copyWith(
      remainingHalfUnits: pass.remainingHalfUnits - cost,
      reservedHalfUnits: consumeReservation
          ? max(0, pass.reservedHalfUnits - cost)
          : pass.reservedHalfUnits,
    );

    final saved = await repository.savePass(updated);
    if (saved.isError) return saved;

    await repository.addTransaction(
      PassTransaction(
        id: _nextTxId(),
        passId: pass.id,
        type: PassTransactionType.redemption,
        deltaHalfUnits: -cost,
        description: '$itemName (${MealTierRules.configFor(tier).shortLabel})',
        createdAt: _clock(),
        mealTier: tier,
        referenceId: orderReferenceId,
      ),
    );

    return Success(updated);
  }

  /// Reserves credits when a student schedules a future meal.
  Future<Result<MealPass>> reserveForSchedule({
    required String userId,
    required MealTier tier,
    required String description,
    required String scheduleId,
  }) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(
        NotFoundFailure(message: 'Activate a Meal Pass to schedule meals.'),
      );
    }

    final cost = MealTierRules.configFor(tier).creditHalfUnits;
    if (pass.availableHalfUnits < cost) {
      return Err(
        InsufficientCreditsFailure(
          message:
              'Need ${Formatters.creditsWord(cost)} to schedule this meal '
              '(${Formatters.creditsWord(pass.availableHalfUnits)} unreserved).',
          requiredHalfUnits: cost,
          availableHalfUnits: pass.availableHalfUnits,
          canAffordStandard:
              pass.availableHalfUnits >= MealTierRules.standard.creditHalfUnits,
        ),
      );
    }

    final updated = pass.copyWith(
      reservedHalfUnits: pass.reservedHalfUnits + cost,
    );
    final saved = await repository.savePass(updated);
    if (saved.isError) return saved;

    await repository.addTransaction(
      PassTransaction(
        id: _nextTxId(),
        passId: pass.id,
        type: PassTransactionType.reservation,
        deltaHalfUnits: -cost,
        description: 'Reserved: $description',
        createdAt: _clock(),
        mealTier: tier,
        referenceId: scheduleId,
      ),
    );

    return Success(updated);
  }

  /// Releases previously reserved credits when a scheduled meal is skipped/cancelled.
  Future<Result<MealPass>> releaseReservation({
    required String userId,
    required int reservedHalfUnits,
    required MealTier tier,
    required String description,
    required String scheduleId,
  }) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(NotFoundFailure(message: 'No active Meal Pass found.'));
    }

    final updated = pass.copyWith(
      reservedHalfUnits: max(0, pass.reservedHalfUnits - reservedHalfUnits),
    );
    final saved = await repository.savePass(updated);
    if (saved.isError) return saved;

    await repository.addTransaction(
      PassTransaction(
        id: _nextTxId(),
        passId: pass.id,
        type: PassTransactionType.release,
        deltaHalfUnits: reservedHalfUnits,
        description: 'Released: $description',
        createdAt: _clock(),
        mealTier: tier,
        referenceId: scheduleId,
      ),
    );

    return Success(updated);
  }

  Future<Result<MealPass>> pausePass({
    required String userId,
    required DateTime pauseUntil,
  }) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(NotFoundFailure(message: 'No active Meal Pass found.'));
    }
    return repository.savePass(
      pass.copyWith(isPaused: true, pauseUntil: pauseUntil),
    );
  }

  Future<Result<MealPass>> resumePass({required String userId}) async {
    final res = await repository.getActivePass(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final pass = res.dataOrNull;
    if (pass == null) {
      return const Err(NotFoundFailure(message: 'No active Meal Pass found.'));
    }
    return repository.savePass(
      pass.copyWith(isPaused: false, clearPauseUntil: true),
    );
  }
}

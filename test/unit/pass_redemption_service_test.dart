import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/core/config/plans.dart';
import 'package:swiggy_stay/core/errors/result.dart';
import 'package:swiggy_stay/core/utils/formatters.dart';
import 'package:swiggy_stay/features/meal_pass/domain/models/meal_pass.dart';
import 'package:swiggy_stay/features/meal_pass/domain/repositories/pass_repository.dart';
import 'package:swiggy_stay/features/meal_pass/domain/services/pass_redemption_service.dart';

class _InMemoryPassRepository implements PassRepository {
  MealPass? pass;
  final List<PassTransaction> txs = [];

  @override
  Future<Result<MealPass?>> getActivePass(String userId) async => Success(pass);

  @override
  Future<Result<MealPass>> savePass(MealPass p) async {
    pass = p;
    return Success(p);
  }

  @override
  Future<Result<List<PassTransaction>>> getTransactions(String passId) async =>
      Success(List.unmodifiable(txs));

  @override
  Future<Result<void>> addTransaction(PassTransaction transaction) async {
    txs.add(transaction);
    return const Success(null);
  }
}

void main() {
  late _InMemoryPassRepository repo;
  late PassRedemptionService service;

  setUp(() {
    repo = _InMemoryPassRepository();
    service = PassRedemptionService(
      repository: repo,
      clock: () => DateTime(2026, 12, 19, 12, 0),
    );
  });

  test(
    'deducts exact 1.0 and 1.5 credits using half-credit integer units',
    () async {
      final starter = PassCatalog.findById('starter');
      await service.purchasePlan(userId: 'u1', plan: starter);
      expect(repo.pass!.remainingHalfUnits, 20); // 10.0 credits

      // Standard meal: 10 -> 9 (20 -> 18 half-units)
      final afterStd = await service.redeemMeal(
        userId: 'u1',
        tier: MealTier.standard,
        itemName: 'Rajma Chawal',
        orderReferenceId: 'O1',
      );
      expect(afterStd.dataOrNull!.remainingHalfUnits, 18);
      expect(Formatters.creditsFromHalfUnits(18), '9');

      // High-Protein meal: 9 -> 7.5 (18 -> 15 half-units)
      final afterHp = await service.redeemMeal(
        userId: 'u1',
        tier: MealTier.highProtein,
        itemName: 'Herb Grilled Chicken Bowl',
        orderReferenceId: 'O2',
      );
      expect(afterHp.dataOrNull!.remainingHalfUnits, 15);
      expect(Formatters.creditsFromHalfUnits(15), '7.5');
      expect(afterHp.dataOrNull!.standardMealsAffordable, 7);
      expect(afterHp.dataOrNull!.highProteinMealsAffordable, 5);
    },
  );

  test(
    'blocks High-Protein when only 1 credit left and suggests Standard',
    () async {
      repo.pass = MealPass(
        id: 'p1',
        userId: 'u1',
        planId: 'starter',
        planName: 'Starter',
        totalHalfUnits: 20,
        remainingHalfUnits: 2, // 1.0 credit
        reservedHalfUnits: 0,
        validFrom: DateTime(2026, 12, 1),
        validUntil: DateTime(2026, 12, 31),
        renewalDate: DateTime(2026, 12, 31),
      );

      final res = await service.redeemMeal(
        userId: 'u1',
        tier: MealTier.highProtein,
        itemName: 'Protein Salad',
        orderReferenceId: 'O3',
      );
      expect(res.isError, isTrue);
      final failure = res.failureOrNull as InsufficientCreditsFailure;
      expect(failure.canAffordStandard, isTrue);
      expect(failure.requiredHalfUnits, 3);
      expect(failure.availableHalfUnits, 2);
    },
  );

  test('rollover caps unused credits at 2 on renewal', () async {
    repo.pass = MealPass(
      id: 'p1',
      userId: 'u1',
      planId: 'starter',
      planName: 'Starter',
      totalHalfUnits: 20,
      remainingHalfUnits: 10, // 5 credits unused
      reservedHalfUnits: 0,
      validFrom: DateTime(2026, 11, 1),
      validUntil: DateTime(2026, 12, 1),
      renewalDate: DateTime(2026, 12, 1),
    );

    final renewed = await service.purchasePlan(
      userId: 'u1',
      plan: PassCatalog.findById('starter'),
    );
    expect(renewed.dataOrNull!.rolloverHalfUnits, 4); // max 2 credits
    expect(renewed.dataOrNull!.remainingHalfUnits, 24); // 10 + 2 credits
  });

  test(
    'reserves and releases credits cleanly and supports Protein Boost',
    () async {
      await service.purchasePlan(
        userId: 'u1',
        plan: PassCatalog.findById('starter'),
      );

      await service.reserveForSchedule(
        userId: 'u1',
        tier: MealTier.highProtein,
        description: 'Tomorrow Dinner',
        scheduleId: 'sch_1',
      );
      expect(repo.pass!.reservedHalfUnits, 3);
      expect(repo.pass!.availableHalfUnits, 17);

      await service.releaseReservation(
        userId: 'u1',
        reservedHalfUnits: 3,
        tier: MealTier.highProtein,
        description: 'Tomorrow Dinner skipped',
        scheduleId: 'sch_1',
      );
      expect(repo.pass!.reservedHalfUnits, 0);
      expect(repo.pass!.availableHalfUnits, 20);

      await service.buyProteinBoost(userId: 'u1');
      expect(repo.pass!.remainingHalfUnits, 30); // +5 credits
    },
  );
}

import '../../../../core/config/meal_tiers.dart';

class TierEarnings {
  const TierEarnings({
    required this.tier,
    required this.mealsFulfilled,
    required this.payoutPerMealInr,
  });

  final MealTier tier;
  final int mealsFulfilled;
  final int payoutPerMealInr;

  int get grossPayoutInr => mealsFulfilled * payoutPerMealInr;
}

class EarningsSummary {
  const EarningsSummary({
    required this.kitchenId,
    required this.periodLabel,
    required this.standard,
    required this.highProtein,
    required this.pendingSettlementInr,
    required this.nextSettlementDate,
    required this.recentPayouts,
  });

  final String kitchenId;
  final String periodLabel;
  final TierEarnings standard;
  final TierEarnings highProtein;
  final int pendingSettlementInr;
  final DateTime nextSettlementDate;
  final List<SettlementRecord> recentPayouts;

  int get totalMeals => standard.mealsFulfilled + highProtein.mealsFulfilled;
  int get totalEarningsInr =>
      standard.grossPayoutInr + highProtein.grossPayoutInr;
  double get highProteinRevenueShare =>
      totalEarningsInr == 0 ? 0 : highProtein.grossPayoutInr / totalEarningsInr;
}

class SettlementRecord {
  const SettlementRecord({
    required this.id,
    required this.date,
    required this.amountInr,
    required this.mealsCount,
    required this.status,
  });

  final String id;
  final DateTime date;
  final int amountInr;
  final int mealsCount;
  final String status;
}

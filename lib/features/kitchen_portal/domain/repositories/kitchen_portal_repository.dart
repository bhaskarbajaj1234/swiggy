import '../../../../core/config/meal_tiers.dart';
import '../../../../core/errors/result.dart';
import '../../../kitchens/domain/models/nutrition_info.dart';
import '../models/demand_forecast.dart';
import '../models/earnings_summary.dart';

abstract interface class KitchenPortalRepository {
  Future<Result<List<HistoricalDemandPoint>>> getDemandHistory(
    String kitchenId,
  );

  Future<Result<void>> saveMenuItemOverride({
    required String itemId,
    required String kitchenId,
    required String itemName,
    required int priceInr,
    required int dailyCap,
    required NutritionInfo nutrition,
  });

  Future<Result<Map<String, NutritionInfo>>> loadNutritionOverrides();

  Future<Result<EarningsSummary>> getEarningsSummary({
    required String kitchenId,
    required List<HistoricalDemandPoint> history,
  });

  Future<Result<int>> countScheduledOrdersForTomorrow({
    required String kitchenId,
    required MealTier tier,
  });
}

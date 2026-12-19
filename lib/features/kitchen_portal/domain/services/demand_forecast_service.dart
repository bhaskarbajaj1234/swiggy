import '../../../../core/config/meal_tiers.dart';
import '../models/demand_forecast.dart';

/// Replaceable forecast contract so a backend ML model can swap in later
/// without changing the Kitchen Portal UI.
abstract interface class DemandForecastService {
  TierForecastBundle forecastForTier({
    required MealTier tier,
    required List<HistoricalDemandPoint> history,
    required Map<String, String> itemNames,
    required ForecastContext context,
    DateTime? startDate,
  });
}

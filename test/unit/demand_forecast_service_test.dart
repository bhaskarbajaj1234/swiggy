import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/features/kitchen_portal/domain/models/demand_forecast.dart';
import 'package:swiggy_stay/features/kitchen_portal/domain/services/statistical_demand_forecast_service.dart';

void main() {
  List<HistoricalDemandPoint> buildSyntheticHistory() {
    final start = DateTime(2026, 9, 20);
    final points = <HistoricalDemandPoint>[];
    for (var i = 0; i < 90; i++) {
      final date = start.add(Duration(days: i));
      final isWeekend =
          date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
      points.add(
        HistoricalDemandPoint(
          date: date,
          kitchenId: 'k_macrobox',
          itemId: 'std_1',
          tier: MealTier.standard,
          unitsSold: isWeekend ? 24 : 40,
        ),
      );
      points.add(
        HistoricalDemandPoint(
          date: date,
          kitchenId: 'k_macrobox',
          itemId: 'hp_1',
          tier: MealTier.highProtein,
          unitsSold: isWeekend ? 14 : 30,
        ),
      );
    }
    return points;
  }

  test(
    'forecasts Standard and High-Protein separately with context factors',
    () {
      const service = StatisticalDemandForecastService();
      final history = buildSyntheticHistory();
      final names = {'std_1': 'Dal Khichdi', 'hp_1': 'Grilled Chicken Bowl'};
      final startDate = DateTime(2026, 12, 20); // Sunday -> tomorrow is Monday

      final baseStd = service.forecastForTier(
        tier: MealTier.standard,
        history: history,
        itemNames: names,
        context: const ForecastContext(scheduledOrdersForDay: 10),
        startDate: startDate,
      );
      final examRainStd = service.forecastForTier(
        tier: MealTier.standard,
        history: history,
        itemNames: names,
        context: const ForecastContext(
          isExamWeek: true,
          isRainyWeather: true,
          scheduledOrdersForDay: 10,
        ),
        startDate: startDate,
      );
      final hpBundle = service.forecastForTier(
        tier: MealTier.highProtein,
        history: history,
        itemNames: names,
        context: const ForecastContext(scheduledOrdersForDay: 12),
        startDate: startDate,
      );

      expect(baseStd.next7Days, hasLength(7));
      expect(
        examRainStd.tomorrow.predictedUnits,
        greaterThan(baseStd.tomorrow.predictedUnits),
      );
      expect(examRainStd.tomorrow.whySummary, contains('exam week'));
      expect(examRainStd.tomorrow.whySummary, contains('rain'));
      expect(
        hpBundle.tomorrow.recommendedPrepQty,
        greaterThanOrEqualTo(hpBundle.tomorrow.predictedUnits),
      );
      expect(
        hpBundle.tomorrow.lowerBound,
        lessThanOrEqualTo(hpBundle.tomorrow.predictedUnits),
      );
      expect(
        hpBundle.tomorrow.upperBound,
        greaterThanOrEqualTo(hpBundle.tomorrow.predictedUnits),
      );
      expect(hpBundle.perItemTomorrow.first.itemName, 'Grilled Chicken Bowl');
    },
  );

  test(
    'respects scheduled-order floor when bookings exceed statistical baseline',
    () {
      const service = StatisticalDemandForecastService();
      final history = buildSyntheticHistory();

      final bundle = service.forecastForTier(
        tier: MealTier.highProtein,
        history: history,
        itemNames: const {'hp_1': 'Grilled Chicken Bowl'},
        context: const ForecastContext(scheduledOrdersForDay: 90),
        startDate: DateTime(2026, 12, 20),
      );
      expect(bundle.tomorrow.predictedUnits, greaterThanOrEqualTo(90));
      expect(
        bundle.tomorrow.whySummary,
        contains('90 meals already scheduled'),
      );
    },
  );
}

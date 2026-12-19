import '../../../../core/config/meal_tiers.dart';

enum WasteRiskLevel {
  low,
  medium,
  high;

  String get label => switch (this) {
    WasteRiskLevel.low => 'Low waste risk',
    WasteRiskLevel.medium => 'Moderate waste risk',
    WasteRiskLevel.high => 'High waste risk',
  };
}

class ForecastContext {
  const ForecastContext({
    this.isExamWeek = false,
    this.isHoliday = false,
    this.isRainyWeather = false,
    this.scheduledOrdersForDay = 0,
  });

  final bool isExamWeek;
  final bool isHoliday;
  final bool isRainyWeather;
  final int scheduledOrdersForDay;

  ForecastContext copyWith({
    bool? isExamWeek,
    bool? isHoliday,
    bool? isRainyWeather,
    int? scheduledOrdersForDay,
  }) => ForecastContext(
    isExamWeek: isExamWeek ?? this.isExamWeek,
    isHoliday: isHoliday ?? this.isHoliday,
    isRainyWeather: isRainyWeather ?? this.isRainyWeather,
    scheduledOrdersForDay: scheduledOrdersForDay ?? this.scheduledOrdersForDay,
  );
}

class HistoricalDemandPoint {
  const HistoricalDemandPoint({
    required this.date,
    required this.kitchenId,
    required this.itemId,
    required this.tier,
    required this.unitsSold,
  });

  final DateTime date;
  final String kitchenId;
  final String itemId;
  final MealTier tier;
  final int unitsSold;
}

class DemandForecastPoint {
  const DemandForecastPoint({
    required this.date,
    required this.tier,
    required this.predictedUnits,
    required this.lowerBound,
    required this.upperBound,
    required this.recommendedPrepQty,
    required this.wasteRisk,
    required this.whySummary,
    this.scheduledBooked = 0,
    this.itemId,
    this.itemName,
  });

  final DateTime date;
  final MealTier tier;
  final int predictedUnits;
  final int lowerBound;
  final int upperBound;
  final int recommendedPrepQty;
  final WasteRiskLevel wasteRisk;
  final String whySummary;
  final int scheduledBooked;
  final String? itemId;
  final String? itemName;
}

class TierForecastBundle {
  const TierForecastBundle({
    required this.tier,
    required this.tomorrow,
    required this.next7Days,
    required this.perItemTomorrow,
  });

  final MealTier tier;
  final DemandForecastPoint tomorrow;
  final List<DemandForecastPoint> next7Days;
  final List<DemandForecastPoint> perItemTomorrow;
}

import 'dart:math';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/utils/formatters.dart';
import '../models/demand_forecast.dart';
import 'demand_forecast_service.dart';

/// Transparent, explainable statistical demand forecaster:
/// - **EWMA** (α = 0.28) captures recent trend drift per tier and per item.
/// - **Weekday seasonality index** compares each weekday's mean to overall mean.
/// - **Context adjustments**: exam week (+12% standard / -6% protein),
///   holiday/weekend (-16% standard / -18% protein), rainy weather (+14%),
///   and floor protection from already-booked scheduled orders.
/// - Outputs confidence bands, recommended prep quantity, waste risk, and a
///   plain-language "why" explanation.
class StatisticalDemandForecastService implements DemandForecastService {
  const StatisticalDemandForecastService({this.alpha = 0.28});

  final double alpha;

  @override
  TierForecastBundle forecastForTier({
    required MealTier tier,
    required List<HistoricalDemandPoint> history,
    required Map<String, String> itemNames,
    required ForecastContext context,
    DateTime? startDate,
  }) {
    final baseDay = startDate ?? DateTime.now();
    final tomorrowDate = DateTime(baseDay.year, baseDay.month, baseDay.day + 1);
    final tierHistory = history.where((h) => h.tier == tier).toList();

    // Aggregate daily totals for the tier.
    final dailyTotals = <String, (DateTime, int)>{};
    for (final point in tierHistory) {
      final key = Formatters.dateKey(point.date);
      final existing = dailyTotals[key];
      if (existing == null) {
        dailyTotals[key] = (point.date, point.unitsSold);
      } else {
        dailyTotals[key] = (existing.$1, existing.$2 + point.unitsSold);
      }
    }

    final sortedDays = dailyTotals.values.toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));

    final overallMean = sortedDays.isEmpty
        ? (tier == MealTier.highProtein ? 28.0 : 48.0)
        : sortedDays.map((e) => e.$2).reduce((a, b) => a + b) /
              sortedDays.length;

    // EWMA level over chronological daily totals.
    var ewma = overallMean;
    for (final day in sortedDays) {
      ewma = alpha * day.$2 + (1 - alpha) * ewma;
    }

    // Weekday seasonality indices relative to overall mean.
    final weekdaySums = <int, List<int>>{};
    for (final day in sortedDays) {
      weekdaySums.putIfAbsent(day.$1.weekday, () => []).add(day.$2);
    }
    final seasonality = <int, double>{};
    for (var wd = 1; wd <= 7; wd++) {
      final values = weekdaySums[wd];
      if (values == null || values.isEmpty || overallMean == 0) {
        seasonality[wd] = 1.0;
      } else {
        final wdMean = values.reduce((a, b) => a + b) / values.length;
        seasonality[wd] = (wdMean / overallMean).clamp(0.55, 1.55);
      }
    }

    // Estimate residual variance for confidence band width.
    var varianceSum = 0.0;
    for (final day in sortedDays) {
      final expected = overallMean * (seasonality[day.$1.weekday] ?? 1.0);
      final diff = day.$2 - expected;
      varianceSum += diff * diff;
    }
    final stdDev = sortedDays.length > 2
        ? sqrt(varianceSum / (sortedDays.length - 1))
        : overallMean * 0.14;

    final next7Days = <DemandForecastPoint>[];
    for (var offset = 0; offset < 7; offset++) {
      final date = tomorrowDate.add(Duration(days: offset));
      final season = seasonality[date.weekday] ?? 1.0;
      var adjustment = 1.0;
      final reasons = <String>[];

      final pctDiff = ((season - 1.0) * 100).round();
      if (pctDiff.abs() >= 6) {
        final wdName = _weekdayLabel(date.weekday);
        reasons.add(
          pctDiff > 0
              ? '${wdName}s run $pctDiff% higher'
              : '${wdName}s run ${pctDiff.abs()}% lower',
        );
      } else {
        reasons.add('${_weekdayLabel(date.weekday)}s track near baseline');
      }

      if (context.isExamWeek) {
        final factor = tier == MealTier.standard ? 1.12 : 0.94;
        adjustment *= factor;
        reasons.add(
          tier == MealTier.standard
              ? 'exam week +12% comfort demand'
              : 'exam week -6% gym demand',
        );
      }
      if (context.isHoliday) {
        final factor = tier == MealTier.standard ? 0.84 : 0.82;
        adjustment *= factor;
        reasons.add('campus holiday dip');
      }
      if (context.isRainyWeather) {
        adjustment *= 1.14;
        reasons.add('rain boosts delivery +14%');
      }

      final scheduled = offset == 0
          ? context.scheduledOrdersForDay
          : max(0, (context.scheduledOrdersForDay * 0.5).round());

      var predicted = max(4, (ewma * season * adjustment).round());
      if (scheduled > predicted) {
        predicted = scheduled + 3;
      }

      final bandHalf = max(2, (stdDev * 0.9).round());
      final lower = max(scheduled, predicted - bandHalf);
      final upper = predicted + bandHalf;

      // Recommend slight buffer above predicted demand (tighter for higher-cost protein tier).
      final buffer = tier == MealTier.highProtein ? 1.04 : 1.07;
      final prepQty = (predicted * buffer).ceil();

      final spreadRatio = predicted == 0 ? 0.0 : (upper - lower) / predicted;
      final wasteRisk = switch (spreadRatio) {
        > 0.45 => WasteRiskLevel.high,
        > 0.28 => WasteRiskLevel.medium,
        _ => WasteRiskLevel.low,
      };

      if (scheduled > 0) {
        reasons.add('$scheduled meals already scheduled');
      }

      next7Days.add(
        DemandForecastPoint(
          date: date,
          tier: tier,
          predictedUnits: predicted,
          lowerBound: lower,
          upperBound: upper,
          recommendedPrepQty: prepQty,
          wasteRisk: wasteRisk,
          whySummary: reasons.join('; '),
          scheduledBooked: scheduled,
        ),
      );
    }

    // Per-item tomorrow breakdown proportional to each item's recent EWMA.
    final itemGroups = <String, List<HistoricalDemandPoint>>{};
    for (final pt in tierHistory) {
      itemGroups.putIfAbsent(pt.itemId, () => []).add(pt);
    }
    final perItemTomorrow = <DemandForecastPoint>[];
    final tomorrowTotal = next7Days.first.predictedUnits;
    final itemEwmas = <String, double>{};
    for (final entry in itemGroups.entries) {
      final list = entry.value..sort((a, b) => a.date.compareTo(b.date));
      var val = list.first.unitsSold.toDouble();
      for (final p in list) {
        val = alpha * p.unitsSold + (1 - alpha) * val;
      }
      itemEwmas[entry.key] = val;
    }
    final sumEwma = itemEwmas.values.fold<double>(0, (a, b) => a + b);

    for (final entry in itemEwmas.entries) {
      final share = sumEwma == 0 ? 1 / itemEwmas.length : entry.value / sumEwma;
      final units = max(2, (tomorrowTotal * share).round());
      final spread = max(1, (units * 0.16).round());
      perItemTomorrow.add(
        DemandForecastPoint(
          date: tomorrowDate,
          tier: tier,
          predictedUnits: units,
          lowerBound: max(1, units - spread),
          upperBound: units + spread,
          recommendedPrepQty: (units * 1.05).ceil(),
          wasteRisk: tier == MealTier.highProtein
              ? WasteRiskLevel.low
              : WasteRiskLevel.medium,
          whySummary:
              '${(share * 100).round()}% share of tomorrow\'s '
              '${MealTierRules.configFor(tier).shortLabel} demand',
          itemId: entry.key,
          itemName: itemNames[entry.key] ?? entry.key,
        ),
      );
    }
    perItemTomorrow.sort(
      (a, b) => b.predictedUnits.compareTo(a.predictedUnits),
    );

    return TierForecastBundle(
      tier: tier,
      tomorrow: next7Days.first,
      next7Days: next7Days,
      perItemTomorrow: perItemTomorrow,
    );
  }

  String _weekdayLabel(int weekday) => switch (weekday) {
    DateTime.monday => 'Monday',
    DateTime.tuesday => 'Tuesday',
    DateTime.wednesday => 'Wednesday',
    DateTime.thursday => 'Thursday',
    DateTime.friday => 'Friday',
    DateTime.saturday => 'Saturday',
    _ => 'Sunday',
  };
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../features/kitchen_portal/domain/models/demand_forecast.dart';
import '../config/meal_tiers.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';

/// Next-7-day demand forecast line chart with shaded confidence band.
class ForecastChart extends StatelessWidget {
  const ForecastChart({super.key, required this.points, required this.tier});

  final List<DemandForecastPoint> points;
  final MealTier tier;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(height: 180);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lineColor = tier == MealTier.highProtein
        ? (isDark ? AppColors.proteinDarkAccent : AppColors.protein)
        : AppColors.primary;
    final gridColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    final maxY =
        (points.map((p) => p.upperBound).reduce((a, b) => a > b ? a : b) * 1.18)
            .ceilToDouble();

    final predSpots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].predictedUnits.toDouble()),
    ];
    final upperSpots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].upperBound.toDouble()),
    ];
    final lowerSpots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].lowerBound.toDouble()),
    ];

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: gridColor, strokeWidth: 1, dashArray: [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      Formatters.weekdayShort(points[idx].date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  );
                },
              ),
            ),
          ),
          betweenBarsData: [
            BetweenBarsData(
              fromIndex: 0,
              toIndex: 1,
              color: lineColor.withValues(alpha: 0.14),
            ),
          ],
          lineBarsData: [
            LineChartBarData(
              spots: upperSpots,
              isCurved: true,
              color: Colors.transparent,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: lowerSpots,
              isCurved: true,
              color: Colors.transparent,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: predSpots,
              isCurved: true,
              color: lineColor,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                      radius: 4,
                      color: lineColor,
                      strokeWidth: 2,
                      strokeColor: isDark
                          ? AppColors.surfaceDark
                          : Colors.white,
                    ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) =>
                  touchedSpots.where((s) => s.barIndex == 2).map((spot) {
                    final pt = points[spot.x.toInt()];
                    return LineTooltipItem(
                      '${Formatters.weekdayShort(pt.date)}: ${pt.predictedUnits} meals\n'
                      '(${pt.lowerBound}–${pt.upperBound} band)',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    );
                  }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/forecast_chart.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/tier_badge.dart';
import '../domain/models/demand_forecast.dart';
import 'kitchen_portal_controller.dart';

class KitchenForecastScreen extends ConsumerStatefulWidget {
  const KitchenForecastScreen({super.key});

  @override
  ConsumerState<KitchenForecastScreen> createState() =>
      _KitchenForecastScreenState();
}

class _KitchenForecastScreenState extends ConsumerState<KitchenForecastScreen> {
  MealTier _selectedTier = MealTier.highProtein;

  @override
  Widget build(BuildContext context) {
    final bundlesAsync = ref.watch(kitchenForecastBundlesProvider);
    final ctx = ref.watch(forecastContextProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _selectedTier == MealTier.highProtein
        ? (isDark ? AppColors.proteinDarkAccent : AppColors.protein)
        : AppColors.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Demand Forecast')),
      body: bundlesAsync.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 150),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(kitchenForecastBundlesProvider),
        ),
        data: (bundles) {
          final active = _selectedTier == MealTier.highProtein
              ? bundles.highProtein
              : bundles.standard;
          final tomorrow = active.tomorrow;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              SegmentedButton<MealTier>(
                segments: const [
                  ButtonSegment(
                    value: MealTier.standard,
                    label: Text('Standard'),
                  ),
                  ButtonSegment(
                    value: MealTier.highProtein,
                    label: Text('High-Protein'),
                    icon: Icon(Icons.bolt_rounded, size: 16),
                  ),
                ],
                selected: {_selectedTier},
                onSelectionChanged: (s) =>
                    setState(() => _selectedTier = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: const Text('Exam week'),
                    selected: ctx.isExamWeek,
                    onSelected: (v) =>
                        ref.read(forecastContextProvider.notifier).state = ctx
                            .copyWith(isExamWeek: v),
                  ),
                  FilterChip(
                    label: const Text('Holiday / Weekend'),
                    selected: ctx.isHoliday,
                    onSelected: (v) =>
                        ref.read(forecastContextProvider.notifier).state = ctx
                            .copyWith(isHoliday: v),
                  ),
                  FilterChip(
                    label: const Text('Rainy weather'),
                    selected: ctx.isRainyWeather,
                    onSelected: (v) =>
                        ref.read(forecastContextProvider.notifier).state = ctx
                            .copyWith(isRainyWeather: v),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TierBadge(tier: _selectedTier, compact: true),
                          const Spacer(),
                          _WasteRiskPill(risk: tomorrow.wasteRisk),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Tomorrow\'s predicted demand',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${tomorrow.predictedUnits}',
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(color: accent),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              'meals (${tomorrow.lowerBound}–${tomorrow.upperBound} range)',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tomorrow.whySummary,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Recommended prep: ${tomorrow.recommendedPrepQty} units',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            '${tomorrow.scheduledBooked} pre-booked',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next 7 days · confidence band',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'EWMA + 90-day weekday seasonality + campus context factors',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ForecastChart(
                        points: active.next7Days,
                        tier: _selectedTier,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Per-item prep plan (tomorrow)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              ...active.perItemTomorrow.map(
                (itemPt) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        itemPt.itemName ?? itemPt.itemId ?? 'Item',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      subtitle: Text(itemPt.whySummary),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${itemPt.recommendedPrepQty} prep',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: accent),
                          ),
                          Text(
                            'est. ${itemPt.predictedUnits}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WasteRiskPill extends StatelessWidget {
  const _WasteRiskPill({required this.risk});
  final WasteRiskLevel risk;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (risk) {
      WasteRiskLevel.low => (
        AppColors.veg.withValues(alpha: 0.12),
        AppColors.veg,
      ),
      WasteRiskLevel.medium => (AppColors.warningSoftLight, AppColors.warning),
      WasteRiskLevel.high => (AppColors.dangerSoftLight, AppColors.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        risk.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

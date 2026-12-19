import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/skeleton_loader.dart';
import 'kitchen_portal_controller.dart';

class KitchenEarningsScreen extends ConsumerWidget {
  const KitchenEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsAsync = ref.watch(kitchenEarningsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings & Settlements')),
      body: earningsAsync.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 110),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (summary) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: const BoxDecoration(
                borderRadius: AppRadius.heroRadius,
                gradient: LinearGradient(
                  colors: [Color(0xFF231F1B), Color(0xFF342A21)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.periodLabel.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFD6CEC4),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.inr(summary.totalEarningsInr),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${summary.totalMeals} fulfilled Stay meals · '
                    '${(summary.highProteinRevenueShare * 100).round()}% revenue from High-Protein',
                    style: const TextStyle(
                      color: Color(0xFFC9C0B5),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Standard tier',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.inr(summary.standard.grossPayoutInr),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            '${summary.standard.mealsFulfilled} meals × '
                            '₹${summary.standard.payoutPerMealInr}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Card(
                    color: isDark
                        ? AppColors.proteinSoftDark
                        : AppColors.proteinSoftLight,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'High-Protein tier',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: proteinAccent),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.inr(summary.highProtein.grossPayoutInr),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: proteinAccent),
                          ),
                          Text(
                            '${summary.highProtein.mealsFulfilled} meals × '
                            '₹${summary.highProtein.payoutPerMealInr}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Pending settlement'),
                subtitle: Text(
                  'Next payout ${Formatters.shortDate(summary.nextSettlementDate)}',
                ),
                trailing: Text(
                  Formatters.inr(summary.pendingSettlementInr),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Recent payouts (mock)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            ...summary.recentPayouts.map(
              (rec) => Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: ListTile(
                  title: Text(rec.id),
                  subtitle: Text(
                    '${Formatters.dayMonthYear(rec.date)} · ${rec.mealsCount} meals',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.inr(rec.amountInr),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        rec.status,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.veg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

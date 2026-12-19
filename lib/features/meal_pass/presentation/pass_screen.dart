import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/config/plans.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/pass_card.dart';
import '../../../core/widgets/protein_boost_card.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/tier_badge.dart';
import '../domain/models/meal_pass.dart';
import 'pass_controller.dart';
import 'widgets/plan_payment_sheet.dart';

class PassScreen extends ConsumerWidget {
  const PassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passAsync = ref.watch(passControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Meal Pass')),
      body: passAsync.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 140),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (passState) {
          final pass = passState.pass;
          final txs = passState.transactions;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (pass != null) ...[
                PassCard(
                  pass: pass,
                  onResume: () =>
                      ref.read(passControllerProvider.notifier).resume(),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: pass.isPaused
                            ? () => ref
                                  .read(passControllerProvider.notifier)
                                  .resume()
                            : () => ref
                                  .read(passControllerProvider.notifier)
                                  .pauseForDays(2),
                        icon: Icon(
                          pass.isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 18,
                        ),
                        label: Text(
                          pass.isPaused ? 'Resume pass' : 'Pause weekend',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _buyBoost(context, ref),
                        icon: const Icon(Icons.bolt_rounded, size: 18),
                        label: const Text('Add Protein Boost'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    borderRadius: AppRadius.heroRadius,
                    gradient: LinearGradient(
                      colors: [Color(0xFF231F1B), Color(0xFF392B1F)],
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'One pass. Two meal tiers.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Predictable monthly spend for hostel meals. '
                        'Choose Standard (1 credit) or upgrade any meal to '
                        'High-Protein Low-Carb (1.5 credits) from the same wallet.',
                        style: TextStyle(
                          color: Color(0xFFD6CEC4),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          TierBadge(tier: MealTier.standard, compact: true),
                          TierBadge(tier: MealTier.highProtein, compact: true),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _TierPriceComparisonCard(),
              const SizedBox(height: AppSpacing.lg),
              Text(
                pass == null ? 'Choose your plan' : 'Switch or renew plan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Max ${PassCatalog.maxRolloverCredits} unused credits roll over automatically on renewal.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              ...PassCatalog.plans.map(
                (plan) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _PlanCard(
                    plan: plan,
                    isActive: pass?.planId == plan.id,
                    onSelect: () => PlanPaymentSheet.show(
                      context,
                      title: '${plan.name} Meal Pass',
                      subtitle:
                          '${plan.baseMeals} credits · ${plan.validityDays} days',
                      amountInr: plan.priceInr,
                      onConfirmPay: () async {
                        final res = await ref
                            .read(passControllerProvider.notifier)
                            .purchasePlan(plan);
                        if (!context.mounted) return;
                        res.fold(
                          onSuccess: (_) =>
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${plan.name} Pass activated (${plan.baseMeals} credits).',
                                  ),
                                ),
                              ),
                          onFailure: (f) => ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(f.message))),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ProteinBoostCard(onBuy: () => _buyBoost(context, ref)),
              if (txs.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Credit history',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                ...txs.take(12).map((tx) => _TransactionRow(tx: tx)),
              ],
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  void _buyBoost(BuildContext context, WidgetRef ref) {
    const pack = PassCatalog.proteinBoost;
    PlanPaymentSheet.show(
      context,
      title: pack.name,
      subtitle: '+${pack.bonusCredits} credits added to your active pass',
      amountInr: pack.priceInr,
      onConfirmPay: () async {
        final res = await ref
            .read(passControllerProvider.notifier)
            .buyProteinBoost();
        if (!context.mounted) return;
        res.fold(
          onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Protein Boost added (+5 credits).')),
          ),
          onFailure: (f) =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(f.message))),
        );
      },
    );
  }
}

class _TierPriceComparisonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Same pass, flexible meal tiers',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceMutedDark
                          : AppColors.surfaceMutedLight,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Standard',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '1 credit',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '₹${PassCatalog.standardMealEquivalentInr} per meal eq.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.proteinSoftDark
                          : AppColors.proteinSoftLight,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'High-Protein',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: proteinAccent),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '1.5 credits',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: proteinAccent),
                        ),
                        Text(
                          '₹${PassCatalog.highProteinMealEquivalentInr} per meal eq.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isActive,
    required this.onSelect,
  });

  final PassPlan plan;
  final bool isActive;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(
          color: plan.isPopular || isActive
              ? AppColors.primary
              : Theme.of(context).colorScheme.outline,
          width: plan.isPopular || isActive ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        plan.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (plan.isPopular) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoftLight,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: const Text(
                            'POPULAR',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        const Text(
                          'ACTIVE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.veg,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${plan.baseMeals} credits · ${plan.validityDays} days · '
                    '~₹${plan.effectivePerStandardMealInr}/std meal',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    plan.tagline,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              onPressed: onSelect,
              child: Text(Formatters.inr(plan.priceInr)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.tx});
  final PassTransaction tx;

  @override
  Widget build(BuildContext context) {
    final positive = tx.deltaHalfUnits >= 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: positive
            ? AppColors.veg.withValues(alpha: 0.12)
            : AppColors.primarySoftLight,
        child: Icon(
          positive ? Icons.add_rounded : Icons.remove_rounded,
          color: positive ? AppColors.veg : AppColors.primary,
          size: 18,
        ),
      ),
      title: Text(
        tx.description,
        style: Theme.of(context).textTheme.titleSmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        Formatters.shortDate(tx.createdAt),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Text(
        '${positive ? '+' : ''}${Formatters.creditsFromHalfUnits(tx.deltaHalfUnits)}',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 14,
          color: positive ? AppColors.veg : AppColors.primaryPressed,
        ),
      ),
    );
  }
}

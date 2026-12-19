import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/credit_badge.dart';
import '../../../core/widgets/dietary_marker.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/macro_chip.dart';
import '../../../core/widgets/protein_boost_card.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../kitchens/presentation/kitchens_controller.dart';
import '../../meal_pass/presentation/pass_controller.dart';
import 'cart_controller.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(selectedCartItemProvider);
    final pass = ref.watch(passControllerProvider).valueOrNull?.pass;
    final checkoutState = ref.watch(checkoutControllerProvider);
    final fallbackMeal = ref.watch(standardFallbackMealProvider).valueOrNull;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meal Cart')),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Your tray is empty',
          message:
              'Pick a meal from Today\'s Kitchens to redeem with your pass.',
          actionLabel: 'Browse kitchens',
          onAction: () => context.go('/student/kitchens'),
        ),
      );
    }

    final cost = item.creditHalfUnits;
    final available = pass?.availableHalfUnits ?? 0;
    final hasPass = pass != null;
    final canAfford = hasPass && !pass.isPaused && available >= cost;
    final canAffordStandard =
        hasPass && available >= MealTierRules.standard.creditHalfUnits;
    final afterRedeem = (available - cost).clamp(0, 999);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(title: const Text('Redeem Meal')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DietaryMarker(dietary: item.dietaryTag),
                      const SizedBox(width: 8),
                      TierBadge(tier: item.tier, compact: true),
                      const Spacer(),
                      CreditBadge(
                        halfUnits: cost,
                        tier: item.tier,
                        large: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    item.kitchenName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  if (item.nutrition != null)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MacroChip(
                          label: 'protein',
                          value: '${item.nutrition!.proteinGrams.toInt()}g',
                          emphasize: item.isHighProtein,
                        ),
                        MacroChip(
                          label: 'carbs',
                          value: '${item.nutrition!.carbsGrams.toInt()}g',
                          emphasize: item.isHighProtein,
                        ),
                        MacroChip(
                          label: 'kcal',
                          value: '${item.nutrition!.calories}',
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
                    'Pass breakdown',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _RowLine(
                    label: 'Menu price (covered by pass)',
                    value: Formatters.inr(item.priceInr),
                    strike: true,
                  ),
                  const SizedBox(height: 6),
                  const _RowLine(label: 'Delivery & taxes', value: '₹0'),
                  const SizedBox(height: 6),
                  _RowLine(
                    label:
                        'Credits used (${item.tier == MealTier.highProtein ? 'High-Protein' : 'Standard'})',
                    value: Formatters.creditsWord(cost),
                    highlightColor: item.isHighProtein
                        ? proteinAccent
                        : AppColors.primary,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  const _RowLine(
                    label: 'To pay now',
                    value: '₹0',
                    bold: true,
                    highlightColor: AppColors.veg,
                  ),
                  if (hasPass) ...[
                    const SizedBox(height: 6),
                    _RowLine(
                      label: 'Balance after this order',
                      value: canAfford
                          ? Formatters.creditsWord(afterRedeem)
                          : '${Formatters.creditsWord(available)} (short)',
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!canAfford) ...[
            const SizedBox(height: AppSpacing.md),
            _InsufficientCreditsPanel(
              hasPass: hasPass,
              isPaused: pass?.isPaused ?? false,
              item: item,
              availableHalfUnits: available,
              fallbackMeal: canAffordStandard ? fallbackMeal : null,
              onSelectFallback: (meal) {
                ref.read(selectedCartItemProvider.notifier).state = meal;
              },
              onBuyBoost: () async {
                final res = await ref
                    .read(passControllerProvider.notifier)
                    .buyProteinBoost();
                if (!context.mounted) return;
                res.fold(
                  onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Protein Boost added (+5 credits).'),
                    ),
                  ),
                  onFailure: (f) =>
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(f.message))),
                );
              },
              onGoToPlans: () => context.go('/student/pass'),
              onResumePass: () =>
                  ref.read(passControllerProvider.notifier).resume(),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: FilledButton(
            onPressed: (!canAfford || checkoutState.isLoading)
                ? null
                : () async {
                    final res = await ref
                        .read(checkoutControllerProvider.notifier)
                        .confirmOrder(item);
                    if (!context.mounted) return;
                    res.fold(
                      onSuccess: (order) => context.pushReplacement(
                        '/student/tracking/${order.id}',
                        extra: order,
                      ),
                      onFailure: (f) =>
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(f.message))),
                    );
                  },
            style: FilledButton.styleFrom(
              backgroundColor: item.isHighProtein
                  ? proteinAccent
                  : AppColors.primary,
              foregroundColor: item.isHighProtein && isDark
                  ? AppColors.bgDark
                  : Colors.white,
            ),
            child: Text(
              checkoutState.isLoading
                  ? 'Placing via Swiggy MCP…'
                  : 'Confirm · ₹0 to pay (${Formatters.creditsWord(cost)})',
            ),
          ),
        ),
      ),
    );
  }
}

class _RowLine extends StatelessWidget {
  const _RowLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.strike = false,
    this.highlightColor,
  });

  final String label;
  final String value;
  final bool bold;
  final bool strike;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold
                ? Theme.of(context).textTheme.titleMedium
                : Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16 : 13.5,
            fontWeight: bold || highlightColor != null
                ? FontWeight.w800
                : FontWeight.w600,
            decoration: strike ? TextDecoration.lineThrough : null,
            color: highlightColor ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _InsufficientCreditsPanel extends StatelessWidget {
  const _InsufficientCreditsPanel({
    required this.hasPass,
    required this.isPaused,
    required this.item,
    required this.availableHalfUnits,
    required this.fallbackMeal,
    required this.onSelectFallback,
    required this.onBuyBoost,
    required this.onGoToPlans,
    required this.onResumePass,
  });

  final bool hasPass;
  final bool isPaused;
  final MenuItem item;
  final int availableHalfUnits;
  final MenuItem? fallbackMeal;
  final void Function(MenuItem meal) onSelectFallback;
  final VoidCallback onBuyBoost;
  final VoidCallback onGoToPlans;
  final VoidCallback onResumePass;

  @override
  Widget build(BuildContext context) {
    if (!hasPass) {
      return Card(
        color: AppColors.warningSoftLight,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Activate a Meal Pass first',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF92400E),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pick Starter (10 meals), Plus (20), or Pro (30) to unlock ₹0 checkout.',
                style: TextStyle(color: Color(0xFF92400E), fontSize: 13),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: onGoToPlans,
                child: const Text('View Meal Pass plans'),
              ),
            ],
          ),
        ),
      );
    }

    if (isPaused) {
      return Card(
        color: AppColors.warningSoftLight,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Meal Pass is currently paused',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF92400E),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: onResumePass,
                child: const Text('Resume pass'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.dangerSoftLight,
            borderRadius: AppRadius.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Not enough credits for ${item.tier == MealTier.highProtein ? 'High-Protein' : 'this'} meal',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Need ${Formatters.creditsWord(item.creditHalfUnits)} · '
                'you have ${Formatters.creditsWord(availableHalfUnits)} left.',
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
              if (fallbackMeal != null) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => onSelectFallback(fallbackMeal!),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimaryLight,
                    backgroundColor: Colors.white,
                  ),
                  child: Text('Switch to ${fallbackMeal!.name} (1 credit)'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProteinBoostCard(onBuy: onBuyBoost, compact: true),
      ],
    );
  }
}

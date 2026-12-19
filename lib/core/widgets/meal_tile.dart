import 'package:flutter/material.dart';

import '../../features/kitchens/domain/models/kitchen.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';
import 'credit_badge.dart';
import 'dietary_marker.dart';
import 'macro_chip.dart';
import 'tier_badge.dart';

class MealTile extends StatelessWidget {
  const MealTile({
    super.key,
    required this.item,
    required this.actionLabel,
    required this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.showKitchenName = false,
  });

  final MenuItem item;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final bool showKitchenName;

  @override
  Widget build(BuildContext context) {
    final nutrition = item.nutrition;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = item.isHighProtein
        ? (isDark ? AppColors.proteinDarkAccent : AppColors.protein)
        : AppColors.primary;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(
          color: item.isHighProtein
              ? accent.withValues(alpha: 0.35)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
          width: item.isHighProtein ? 1.2 : 1,
        ),
      ),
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
                CreditBadge(halfUnits: item.creditHalfUnits, tier: item.tier),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(item.name, style: Theme.of(context).textTheme.titleMedium),
            if (showKitchenName) ...[
              const SizedBox(height: 2),
              Text(
                item.kitchenName,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              item.description,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (nutrition != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  MacroChip(
                    label: 'protein',
                    value: '${nutrition.proteinGrams.toStringAsFixed(0)}g',
                    emphasize: item.isHighProtein,
                  ),
                  MacroChip(
                    label: 'carbs',
                    value: '${nutrition.carbsGrams.toStringAsFixed(0)}g',
                    emphasize: item.isHighProtein,
                  ),
                  MacroChip(label: 'kcal', value: '${nutrition.calories}'),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Menu value ${Formatters.inr(item.priceInr)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(decoration: TextDecoration.lineThrough),
                    ),
                    Text(
                      '₹0 at checkout',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: accent),
                    ),
                  ],
                ),
                const Spacer(),
                if (secondaryActionLabel != null &&
                    onSecondaryAction != null) ...[
                  OutlinedButton(
                    onPressed: onSecondaryAction,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(secondaryActionLabel!),
                  ),
                  const SizedBox(width: 8),
                ],
                FilledButton(
                  onPressed: item.isAvailable ? onAction : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: item.isHighProtein && isDark
                        ? AppColors.bgDark
                        : Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(item.isAvailable ? actionLabel : 'Sold out'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

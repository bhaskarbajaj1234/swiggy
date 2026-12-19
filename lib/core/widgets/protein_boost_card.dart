import 'package:flutter/material.dart';

import '../config/plans.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';

/// Promotional card for the optional Protein Boost top-up inside the same pass.
class ProteinBoostCard extends StatelessWidget {
  const ProteinBoostCard({
    super.key,
    required this.onBuy,
    this.pack = PassCatalog.proteinBoost,
    this.compact = false,
  });

  final ProteinBoostPack pack;
  final VoidCallback onBuy;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.proteinSoftDark : AppColors.proteinSoftLight;
    final accent = isDark ? AppColors.proteinDarkAccent : AppColors.protein;

    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(Icons.bolt_rounded, color: accent, size: 24),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pack.name} · +${pack.bonusCredits} credits',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: accent),
                ),
                const SizedBox(height: 2),
                Text(
                  'Standard ₹${PassCatalog.standardMealEquivalentInr} vs '
                  'High-Protein ₹${PassCatalog.highProteinMealEquivalentInr} equiv.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          FilledButton(
            onPressed: onBuy,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: isDark ? AppColors.bgDark : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(0, 44),
            ),
            child: Text(Formatters.inr(pack.priceInr)),
          ),
        ],
      ),
    );
  }
}

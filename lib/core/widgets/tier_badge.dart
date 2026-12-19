import 'package:flutter/material.dart';

import '../config/meal_tiers.dart';
import '../theme/design_tokens.dart';

class TierBadge extends StatelessWidget {
  const TierBadge({super.key, required this.tier, this.compact = false});

  final MealTier tier;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isProtein = tier == MealTier.highProtein;

    final bg = isProtein
        ? (isDark ? AppColors.proteinSoftDark : AppColors.proteinSoftLight)
        : (isDark ? AppColors.surfaceMutedDark : AppColors.surfaceMutedLight);
    final fg = isProtein
        ? (isDark ? AppColors.proteinDarkAccent : AppColors.protein)
        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight);
    final border = isProtein
        ? fg.withValues(alpha: 0.28)
        : (isDark ? AppColors.borderDark : AppColors.borderLight);

    return Semantics(
      label: isProtein ? 'High-Protein Low-Carb tier' : 'Standard tier',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isProtein) ...[
              Icon(Icons.bolt_rounded, size: compact ? 12 : 14, color: fg),
              const SizedBox(width: 3),
            ],
            Text(
              compact
                  ? MealTierRules.configFor(tier).shortLabel
                  : MealTierRules.configFor(tier).label,
              style: TextStyle(
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

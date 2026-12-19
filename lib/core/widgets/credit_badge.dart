import 'package:flutter/material.dart';

import '../config/meal_tiers.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';

class CreditBadge extends StatelessWidget {
  const CreditBadge({
    super.key,
    required this.halfUnits,
    this.tier,
    this.large = false,
  });

  final int halfUnits;
  final MealTier? tier;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isProtein = tier == MealTier.highProtein || halfUnits == 3;
    final fg = isProtein
        ? (isDark ? AppColors.proteinDarkAccent : AppColors.protein)
        : AppColors.primary;
    final bg = isProtein
        ? (isDark ? AppColors.proteinSoftDark : AppColors.proteinSoftLight)
        : (isDark ? AppColors.primarySoftDark : AppColors.primarySoftLight);

    return Semantics(
      label: Formatters.creditsWord(halfUnits),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 12 : 8,
          vertical: large ? 6 : 4,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: large ? 15 : 13,
              color: fg,
            ),
            const SizedBox(width: 4),
            Text(
              Formatters.creditsWord(halfUnits),
              style: TextStyle(
                fontSize: large ? 13 : 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

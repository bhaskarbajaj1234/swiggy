import 'package:flutter/material.dart';

import '../../features/meal_pass/domain/models/meal_pass.dart';
import '../config/plans.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';

/// Signature Meal Pass wallet card with animated credit balance count.
class PassCard extends StatelessWidget {
  const PassCard({super.key, required this.pass, this.onTap, this.onResume});

  final MealPass pass;
  final VoidCallback? onTap;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    final progress = pass.totalHalfUnits == 0
        ? 0.0
        : (pass.availableHalfUnits / pass.totalHalfUnits).clamp(0.0, 1.0);

    return Semantics(
      label:
          '${pass.planName} Meal Pass, '
          '${Formatters.creditsFromHalfUnits(pass.availableHalfUnits)} credits left, '
          'about ${pass.standardMealsAffordable} standard or '
          '${pass.highProteinMealsAffordable} high-protein meals',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.heroRadius,
          child: Ink(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadius.heroRadius,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF231F1B), Color(0xFF332920)],
              ),
              boxShadow: AppElevation.cardLight,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${pass.planName.toUpperCase()} PASS',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Color(0xFFFFB270),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (pass.isPaused)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: const Text(
                          'PAUSED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFCD34D),
                          ),
                        ),
                      )
                    else
                      Text(
                        'Renews ${Formatters.shortDate(pass.renewalDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD6CEC4),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: pass.availableHalfUnits / 2.0),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        final roundedHalf = (value * 2).round();
                        return Text(
                          Formatters.creditsFromHalfUnits(roundedHalf),
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.0,
                            letterSpacing: -1.0,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        'credits left',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE7DFD5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'About ${pass.standardMealsAffordable} standard or '
                  '${pass.highProteinMealsAffordable} high-protein meals',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFC9C0B5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Icon(
                      Icons.autorenew_rounded,
                      size: 14,
                      color: Color(0xFFC9C0B5),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        pass.reservedHalfUnits > 0
                            ? '${Formatters.creditsWord(pass.reservedHalfUnits)} reserved for planner · '
                                  'max ${PassCatalog.maxRolloverCredits} rollover'
                            : 'Max ${PassCatalog.maxRolloverCredits} unused credits roll over',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFC9C0B5),
                        ),
                      ),
                    ),
                    if (pass.isPaused && onResume != null)
                      TextButton(
                        onPressed: onResume,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFFB270),
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text('Resume'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

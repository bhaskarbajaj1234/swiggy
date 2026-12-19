import 'package:flutter/material.dart';

import '../../features/schedule/domain/models/scheduled_meal.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';
import 'credit_badge.dart';
import 'tier_badge.dart';

class ScheduleSlotCard extends StatelessWidget {
  const ScheduleSlotCard({
    super.key,
    required this.slotType,
    required this.meal,
    required this.onAdd,
    required this.onSkip,
    required this.onTogglePause,
    required this.onEdit,
  });

  final MealSlotType slotType;
  final ScheduledMeal? meal;
  final VoidCallback onAdd;
  final VoidCallback onSkip;
  final VoidCallback onTogglePause;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final slotIcon = switch (slotType) {
      MealSlotType.breakfast => Icons.wb_twilight_rounded,
      MealSlotType.lunch => Icons.wb_sunny_rounded,
      MealSlotType.dinner => Icons.nightlight_round,
    };

    if (meal == null) {
      return Card(
        child: InkWell(
          onTap: onAdd,
          borderRadius: AppRadius.cardRadius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(slotIcon, color: AppColors.primary, size: 22),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slotType.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'No meal planned · tap to assign',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final m = meal!;
    final isSkipped = m.status == ScheduledMealStatus.skipped;
    final isPaused = m.status == ScheduledMealStatus.paused;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(slotIcon, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  '${slotType.label} · ${Formatters.timeHm(m.scheduledAt)}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isSkipped
                        ? AppColors.dangerSoftLight
                        : isPaused
                        ? AppColors.warningSoftLight
                        : AppColors.infoSoftLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    m.status.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isSkipped
                          ? AppColors.danger
                          : isPaused
                          ? AppColors.warning
                          : AppColors.info,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              m.itemName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                decoration: isSkipped ? TextDecoration.lineThrough : null,
              ),
            ),
            Text(m.kitchenName, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TierBadge(tier: m.tier, compact: true),
                CreditBadge(halfUnits: m.reservedHalfUnits, tier: m.tier),
                if (m.proteinGrams > 0)
                  Text(
                    '${m.proteinGrams.toStringAsFixed(0)}g protein',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
              ],
            ),
            if (!isSkipped && m.status != ScheduledMealStatus.placed) ...[
              const SizedBox(height: 10),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: onEdit, child: const Text('Swap')),
                  TextButton(
                    onPressed: onTogglePause,
                    child: Text(isPaused ? 'Resume' : 'Pause'),
                  ),
                  TextButton(
                    onPressed: onSkip,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    child: const Text('Skip & refund'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/credit_badge.dart';
import '../../../core/widgets/schedule_slot.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../domain/models/scheduled_meal.dart';
import 'schedule_controller.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  int _selectedDayIndex = 1; // Default to Tomorrow for demo flow.

  List<DateTime> _days() {
    final now = DateTime.now();
    return List.generate(7, (i) => DateTime(now.year, now.month, now.day + i));
  }

  @override
  Widget build(BuildContext context) {
    final scheduleAsync = ref.watch(scheduleControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final days = _days();
    final selectedDate = days[_selectedDayIndex];
    final selectedKey = Formatters.dateKey(selectedDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(title: const Text('Meal Planner')),
      body: scheduleAsync.when(
        loading: () => const SkeletonList(itemCount: 3, itemHeight: 112),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (state) {
          final dayMeals = state.meals
              .where((m) => m.dateKey == selectedKey)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (user?.fitnessGoal.prefersProtein == true ||
                  state.summary.highProteinMealsCount > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.proteinSoftDark
                        : AppColors.proteinSoftLight,
                    borderRadius: AppRadius.cardRadius,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.bolt_rounded, color: proteinAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          state.summary.totalMealsPlanned == 0
                              ? 'Schedule High-Protein meals to track your weekly protein intake.'
                              : state.summary.displayLine,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: proteinAccent),
                        ),
                      ),
                    ],
                  ),
                ),
              SizedBox(
                height: 74,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final d = days[index];
                    final selected = index == _selectedDayIndex;
                    final key = Formatters.dateKey(d);
                    final hasMeals = state.meals.any(
                      (m) =>
                          m.dateKey == key &&
                          m.status == ScheduledMealStatus.scheduled,
                    );
                    return InkWell(
                      onTap: () => setState(() => _selectedDayIndex = index),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 60,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              Formatters.weekdayShort(d),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.9)
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasMeals
                                    ? (selected ? Colors.white : AppColors.veg)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                Formatters.relativeDay(selectedDate),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                'Credits reserve now and auto-release if you skip before cutoff.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              ...MealSlotType.values.map((slot) {
                final meal = dayMeals
                    .where(
                      (m) =>
                          m.slot == slot &&
                          m.status != ScheduledMealStatus.skipped,
                    )
                    .firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ScheduleSlotCard(
                    slotType: slot,
                    meal: meal,
                    onAdd: () => _pickMealForSlot(selectedDate, slot),
                    onEdit: () =>
                        _pickMealForSlot(selectedDate, slot, existing: meal),
                    onTogglePause: () {
                      if (meal != null) {
                        ref
                            .read(scheduleControllerProvider.notifier)
                            .togglePause(meal);
                      }
                    },
                    onSkip: () async {
                      if (meal == null) return;
                      final res = await ref
                          .read(scheduleControllerProvider.notifier)
                          .skip(meal);
                      if (!context.mounted) return;
                      res.fold(
                        onSuccess: (_) =>
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Skipped · ${Formatters.creditsWord(meal.reservedHalfUnits)} released.',
                                ),
                              ),
                            ),
                        onFailure: (f) => ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(f.message))),
                      );
                    },
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Evening-before reminders are scheduled locally at 8:00 PM.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickMealForSlot(
    DateTime date,
    MealSlotType slot, {
    ScheduledMeal? existing,
  }) async {
    final user = ref.read(authControllerProvider).valueOrNull;
    final res = await ref
        .read(kitchenRepositoryProvider)
        .searchMenuItems(
          addressId: user?.selectedAddressId ?? 'addr_hostel_b',
          query: '',
        );
    final items = res.dataOrNull ?? const [];
    if (!mounted || items.isEmpty) return;

    final chosen = await showModalBottomSheet<MenuItem>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 500),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  'Pick meal for ${slot.label}',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    final m = items[i];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        side: BorderSide(
                          color: Theme.of(ctx).colorScheme.outline,
                        ),
                      ),
                      title: Text(
                        m.name,
                        style: Theme.of(ctx).textTheme.titleSmall,
                      ),
                      subtitle: Row(
                        children: [
                          TierBadge(tier: m.tier, compact: true),
                          const SizedBox(width: 6),
                          if (m.nutrition != null)
                            Text('${m.nutrition!.proteinGrams.toInt()}g P'),
                        ],
                      ),
                      trailing: CreditBadge(
                        halfUnits: m.creditHalfUnits,
                        tier: m.tier,
                      ),
                      onTap: () => Navigator.pop(ctx, m),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen == null || !mounted) return;
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      slot.defaultHour,
      0,
    );

    final result = existing == null
        ? await ref
              .read(scheduleControllerProvider.notifier)
              .assignSlot(scheduledAt: scheduledAt, slot: slot, item: chosen)
        : await ref
              .read(scheduleControllerProvider.notifier)
              .swapItem(existing, chosen);

    if (!mounted) return;
    result.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${chosen.name} scheduled (${Formatters.creditsWord(chosen.creditHalfUnits)} reserved).',
          ),
        ),
      ),
      onFailure: (f) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(f.message))),
    );
  }
}

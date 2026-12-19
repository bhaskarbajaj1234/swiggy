import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/mcp_debug_sheet.dart';
import '../../../core/widgets/meal_tile.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../orders/presentation/cart_controller.dart';
import '../../schedule/domain/models/scheduled_meal.dart';
import '../../schedule/presentation/schedule_controller.dart';
import '../domain/models/kitchen.dart';
import 'kitchens_controller.dart';

class KitchenDetailScreen extends ConsumerStatefulWidget {
  const KitchenDetailScreen({super.key, required this.kitchenId, this.kitchen});

  final String kitchenId;
  final Kitchen? kitchen;

  @override
  ConsumerState<KitchenDetailScreen> createState() =>
      _KitchenDetailScreenState();
}

class _KitchenDetailScreenState extends ConsumerState<KitchenDetailScreen> {
  TierFilter _tierFilter = TierFilter.all;

  @override
  Widget build(BuildContext context) {
    final kitchenName = widget.kitchen?.name ?? 'Partner Kitchen';
    final menuAsync = ref.watch(
      kitchenMenuProvider((id: widget.kitchenId, name: kitchenName)),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(
        title: Text(kitchenName),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.screenPadding),
            child: McpDebugPill(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.kitchen != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                4,
                AppSpacing.screenPadding,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: AppColors.veg,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.kitchen!.rating.toStringAsFixed(1)} · '
                    '${widget.kitchen!.etaMinutes} min · '
                    '${widget.kitchen!.area}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.xs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All meals'),
                    selected: _tierFilter == TierFilter.all,
                    onSelected: (_) =>
                        setState(() => _tierFilter = TierFilter.all),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Standard · 1 cr'),
                    selected: _tierFilter == TierFilter.standard,
                    onSelected: (_) =>
                        setState(() => _tierFilter = TierFilter.standard),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    avatar: Icon(
                      Icons.bolt_rounded,
                      size: 15,
                      color: _tierFilter == TierFilter.highProtein
                          ? proteinAccent
                          : null,
                    ),
                    label: const Text('High-Protein · 1.5 cr'),
                    selected: _tierFilter == TierFilter.highProtein,
                    selectedColor: isDark
                        ? AppColors.proteinSoftDark
                        : AppColors.proteinSoftLight,
                    onSelected: (_) =>
                        setState(() => _tierFilter = TierFilter.highProtein),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: menuAsync.when(
              loading: () => const SkeletonList(itemCount: 4, itemHeight: 158),
              error: (err, _) => ErrorState(
                message: err.toString().replaceFirst('Exception: ', ''),
                onRetry: () => ref.invalidate(
                  kitchenMenuProvider((
                    id: widget.kitchenId,
                    name: kitchenName,
                  )),
                ),
              ),
              data: (items) {
                final filtered = switch (_tierFilter) {
                  TierFilter.all => items,
                  TierFilter.standard =>
                    items.where((m) => m.tier == MealTier.standard).toList(),
                  TierFilter.highProtein =>
                    items.where((m) => m.tier == MealTier.highProtein).toList(),
                };
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.no_meals_rounded,
                    title: 'No meals in this tier today',
                    message: 'High-Protein Low-Carb requires ≥ 30g protein and ≤ 30g carbs per serving.',
                    actionLabel: 'Show all meals',
                    onAction: () =>
                        setState(() => _tierFilter = TierFilter.all),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return MealTile(
                      item: item,
                      actionLabel: 'Redeem',
                      secondaryActionLabel: 'Schedule',
                      onAction: () {
                        ref.read(selectedCartItemProvider.notifier).state =
                            item;
                        context.push('/student/cart');
                      },
                      onSecondaryAction: () => _scheduleTomorrow(context, item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _scheduleTomorrow(BuildContext context, MenuItem item) async {
    final now = DateTime.now();
    final tomorrowDinner = DateTime(now.year, now.month, now.day + 1, 20, 0);
    final res = await ref
        .read(scheduleControllerProvider.notifier)
        .assignSlot(
          scheduledAt: tomorrowDinner,
          slot: MealSlotType.dinner,
          item: item,
        );
    if (!context.mounted) return;
    res.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Scheduled ${item.name} for tomorrow dinner '
            '(${Formatters.creditsWord(item.creditHalfUnits)} reserved).',
          ),
        ),
      ),
      onFailure: (f) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(f.message))),
    );
  }
}

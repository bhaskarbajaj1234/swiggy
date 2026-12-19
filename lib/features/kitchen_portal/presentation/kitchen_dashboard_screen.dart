import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/macro_chip.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../auth/domain/models/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../orders/domain/models/order.dart';
import 'kitchen_menu_editor_sheet.dart';
import 'kitchen_portal_controller.dart';

class KitchenDashboardScreen extends ConsumerWidget {
  const KitchenDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kitchenName = ref.watch(managedKitchenNameProvider);
    final ordersAsync = ref.watch(kitchenIncomingOrdersProvider);
    final menuAsync = ref.watch(kitchenMenuManagedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kitchenName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              'Partner Kitchen · Cutoff 11:30 AM / 7:30 PM',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await ref
                  .read(authControllerProvider.notifier)
                  .switchRole(UserRole.student);
              if (context.mounted) context.go('/student/kitchens');
            },
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Student'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text(
            'Incoming Stay orders',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          ordersAsync.when(
            loading: () => const SizedBox(
              height: 110,
              child: SkeletonList(itemCount: 1, itemHeight: 90),
            ),
            error: (e, _) => Text(e.toString()),
            data: (orders) {
              if (orders.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'No live orders yet',
                      message: 'Orders placed from the Student app appear here immediately.',
                    ),
                  ),
                );
              }
              return Column(
                children: orders.take(5).map((o) {
                  final nextAction = switch (o.status) {
                    OrderStatus.placed => (
                      'Accept & Prepare',
                      OrderStatus.preparing,
                    ),
                    OrderStatus.preparing => ('Mark Ready', OrderStatus.ready),
                    _ => null,
                  };
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                TierBadge(tier: o.tier, compact: true),
                                const SizedBox(width: 8),
                                Text(
                                  o.id,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium,
                                ),
                                const Spacer(),
                                Text(
                                  o.status.label,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: AppColors.primary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              o.itemName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Deliver to ${o.addressLabel}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (nextAction != null) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton(
                                  onPressed: () => ref
                                      .read(kitchenPortalActionsProvider)
                                      .advanceOrder(o, nextAction.$2),
                                  child: Text(nextAction.$1),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Today\'s menu & macro caps',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'High-Protein items require ≥30g protein & ≤30g carbs (₹220 cap).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          menuAsync.when(
            loading: () => const SizedBox(
              height: 220,
              child: SkeletonList(itemCount: 2, itemHeight: 96),
            ),
            error: (e, _) => Text(e.toString()),
            data: (items) => Column(
              children: items.map((item) {
                final n = item.nutrition;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TierBadge(tier: item.tier, compact: true),
                              const SizedBox(width: 8),
                              Text(
                                'Cap ${item.availableQty}/day',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const Spacer(),
                              Text(
                                Formatters.inr(item.priceInr),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (n != null) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                MacroChip(
                                  label: 'protein',
                                  value: '${n.proteinGrams.toInt()}g',
                                  emphasize: item.isHighProtein,
                                ),
                                MacroChip(
                                  label: 'carbs',
                                  value: '${n.carbsGrams.toInt()}g',
                                  emphasize: item.isHighProtein,
                                ),
                                MacroChip(
                                  label: 'kcal',
                                  value: '${n.calories}',
                                ),
                              ],
                            ),
                          ],
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () =>
                                  KitchenMenuEditorSheet.show(context, item),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit tier & macros'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

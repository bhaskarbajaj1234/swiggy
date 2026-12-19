import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/credit_badge.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../kitchens/domain/models/nutrition_info.dart';
import '../../auth/domain/models/user_profile.dart';
import '../domain/models/order.dart';
import 'cart_controller.dart';

class OrdersHistoryScreen extends ConsumerWidget {
  const OrdersHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(userOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: ordersAsync.when(
        loading: () => const SkeletonList(itemCount: 4, itemHeight: 112),
        error: (err, _) => ErrorState(
          message: err.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.invalidate(userOrdersProvider),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Your redeemed and scheduled meals will show up here.',
              actionLabel: 'Order a meal',
              onAction: () => context.go('/student/kitchens'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final o = orders[index];
              return Card(
                child: InkWell(
                  borderRadius: AppRadius.cardRadius,
                  onTap: () =>
                      context.push('/student/tracking/${o.id}', extra: o),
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
                              o.status.label,
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            const Spacer(),
                            CreditBadge(
                              halfUnits: o.creditHalfUnits,
                              tier: o.tier,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          o.itemName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${o.kitchenName} · ${Formatters.relativeDay(o.placedAt)} · '
                          '${o.proteinGrams.toInt()}g protein',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (o.rating != null)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${o.rating}/5',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                                ],
                              )
                            else
                              TextButton(
                                onPressed: () =>
                                    _showRateDialog(context, ref, o),
                                child: const Text('Rate meal'),
                              ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(selectedCartItemProvider.notifier)
                                    .state = MenuItem(
                                  id: o.itemId,
                                  kitchenId: o.kitchenId,
                                  kitchenName: o.kitchenName,
                                  name: o.itemName,
                                  description: 'Reorder from ${o.kitchenName}',
                                  priceInr: o.menuPriceInr,
                                  dietaryTag: DietaryPreference.veg,
                                  category: 'Meals',
                                  isAvailable: true,
                                  availableQty: 10,
                                  nutrition: NutritionInfo(
                                    proteinGrams: o.proteinGrams,
                                    carbsGrams: o.carbsGrams,
                                    fatGrams: 12,
                                    calories: o.calories,
                                    claimedTier: o.tier,
                                  ),
                                );
                                context.push('/student/cart');
                              },
                              child: const Text('Reorder'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showRateDialog(
    BuildContext context,
    WidgetRef ref,
    MealOrder order,
  ) async {
    var selectedRating = 5;
    final feedbackCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Rate ${order.itemName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    icon: Icon(
                      i < selectedRating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.warning,
                    ),
                    onPressed: () => setState(() => selectedRating = i + 1),
                  ),
                ),
              ),
              TextField(
                controller: feedbackCtrl,
                decoration: const InputDecoration(
                  hintText: 'Quick note for the kitchen (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (submitted == true) {
      await ref
          .read(orderRepositoryProvider)
          .submitRating(
            orderId: order.id,
            rating: selectedRating,
            feedback: feedbackCtrl.text.trim(),
          );
      ref.invalidate(userOrdersProvider);
    }
    feedbackCtrl.dispose();
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/credit_badge.dart';
import '../../../core/widgets/macro_chip.dart';
import '../../../core/widgets/mcp_debug_sheet.dart';
import '../../../core/widgets/order_status_stepper.dart';
import '../../../core/widgets/tier_badge.dart';
import '../domain/models/order.dart';
import 'cart_controller.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final String orderId;
  final MealOrder? initialOrder;

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  MealOrder? _order;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    _poller = Timer.periodic(const Duration(seconds: 4), (_) => _pollStatus());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _pollStatus() async {
    final current = _order;
    if (current == null || current.status == OrderStatus.delivered) {
      _poller?.cancel();
      return;
    }
    final res = await ref
        .read(orderRepositoryProvider)
        .refreshOrderStatus(current);
    if (!mounted) return;
    res.fold(
      onSuccess: (updated) {
        setState(() => _order = updated);
        ref.invalidate(userOrdersProvider);
      },
      onFailure: (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Track Order')),
        body: const Center(child: Text('Order details unavailable.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Order ${order.id}'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.screenPadding),
            child: McpDebugPill(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.status.label,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      if (order.etaMinutes > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoftLight,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${order.etaMinutes} min',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Delivering to ${order.addressLabel} · ${order.deliveryPartnerName}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OrderStatusStepper(status: order.status),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TierBadge(tier: order.tier, compact: true),
                      const Spacer(),
                      CreditBadge(
                        halfUnits: order.creditHalfUnits,
                        tier: order.tier,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    order.itemName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    order.kitchenName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      MacroChip(
                        label: 'protein',
                        value: '${order.proteinGrams.toInt()}g',
                        emphasize: order.tier.id == 'high_protein',
                      ),
                      MacroChip(
                        label: 'carbs',
                        value: '${order.carbsGrams.toInt()}g',
                      ),
                      MacroChip(label: 'kcal', value: '${order.calories}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${order.paymentMethod} · ₹0 charged at order · '
                    '${Formatters.inr(order.menuPriceInr)} menu value',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: _pollStatus,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh live status (MCP)'),
          ),
          const SizedBox(height: AppSpacing.xs),
          FilledButton(
            onPressed: () => context.go('/student/kitchens'),
            child: const Text('Back to kitchens'),
          ),
        ],
      ),
    );
  }
}

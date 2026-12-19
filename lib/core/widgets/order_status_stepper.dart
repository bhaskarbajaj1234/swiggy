import 'package:flutter/material.dart';

import '../../features/orders/domain/models/order.dart';
import '../theme/design_tokens.dart';

class OrderStatusStepper extends StatelessWidget {
  const OrderStatusStepper({super.key, required this.status});

  final OrderStatus status;

  static const _steps = [
    (label: 'Placed', icon: Icons.receipt_long_rounded),
    (label: 'Preparing', icon: Icons.soup_kitchen_rounded),
    (label: 'On the way', icon: Icons.delivery_dining_rounded),
    (label: 'Delivered', icon: Icons.check_circle_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final current = status.stepIndex;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = isDark
        ? AppColors.surfaceMutedDark
        : AppColors.surfaceMutedLight;

    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= current ? AppColors.primary : inactiveColor,
                    border: Border.all(
                      color: i == current
                          ? AppColors.primaryPressed
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    _steps[i].icon,
                    size: 20,
                    color: i <= current
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _steps[i].label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: i <= current
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: i == current
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          if (i < _steps.length - 1)
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: i < current ? AppColors.primary : inactiveColor,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

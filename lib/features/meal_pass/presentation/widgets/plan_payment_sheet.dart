import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/utils/formatters.dart';

/// Mock payment sheet for purchasing a Meal Pass plan or Protein Boost add-on.
class PlanPaymentSheet extends StatefulWidget {
  const PlanPaymentSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amountInr,
    required this.onConfirmPay,
  });

  final String title;
  final String subtitle;
  final int amountInr;
  final Future<void> Function() onConfirmPay;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int amountInr,
    required Future<void> Function() onConfirmPay,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => PlanPaymentSheet(
        title: title,
        subtitle: subtitle,
        amountInr: amountInr,
        onConfirmPay: onConfirmPay,
      ),
    );
  }

  @override
  State<PlanPaymentSheet> createState() => _PlanPaymentSheetState();
}

class _PlanPaymentSheetState extends State<PlanPaymentSheet> {
  String _method = 'UPI · student@okaxis';
  bool _processing = false;

  static const _methods = [
    'UPI · student@okaxis',
    'Swiggy Money Wallet',
    'RuPay / Debit Card •••• 4821',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Complete mock payment',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.title} — ${widget.subtitle}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            RadioGroup<String>(
              groupValue: _method,
              onChanged: (v) {
                if (v != null) setState(() => _method = v);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _methods
                    .map(
                      (m) => RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        title: Text(m),
                        value: m,
                        activeColor: AppColors.primary,
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _processing
                  ? null
                  : () async {
                      setState(() => _processing = true);
                      await Future<void>.delayed(
                        const Duration(milliseconds: 450),
                      );
                      await widget.onConfirmPay();
                      if (context.mounted) Navigator.pop(context);
                    },
              child: Text(
                _processing
                    ? 'Processing…'
                    : 'Pay ${Formatters.inr(widget.amountInr)} (Mock)',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

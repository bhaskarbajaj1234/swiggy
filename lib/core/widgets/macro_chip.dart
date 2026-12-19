import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class MacroChip extends StatelessWidget {
  const MacroChip({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.proteinDarkAccent : AppColors.protein;
    final bg = emphasize
        ? (isDark ? AppColors.proteinSoftDark : AppColors.proteinSoftLight)
        : (isDark ? AppColors.surfaceMutedDark : AppColors.surfaceMutedLight);
    final fg = emphasize
        ? accent
        : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        '$value $label',
        style: TextStyle(
          fontSize: 11,
          fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

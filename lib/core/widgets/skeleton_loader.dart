import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Pulsing skeleton placeholder for MCP-backed lists (instead of spinners).
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.itemCount = 4, this.itemHeight = 124});

  final int itemCount;
  final double itemHeight;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? AppColors.surfaceMutedDark
        : AppColors.surfaceMutedLight;
    final highlight = isDark ? AppColors.borderDark : const Color(0xFFEAE3DA);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(base, highlight, _controller.value)!;
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          itemCount: widget.itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (_, _) => Container(
            height: widget.itemHeight,
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.cardRadius,
            ),
          ),
        );
      },
    );
  }
}

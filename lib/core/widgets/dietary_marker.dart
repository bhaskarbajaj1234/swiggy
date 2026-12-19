import 'package:flutter/material.dart';

import '../../features/auth/domain/models/user_profile.dart';
import '../theme/design_tokens.dart';

/// Standard Indian FSSAI-style square dietary indicator.
class DietaryMarker extends StatelessWidget {
  const DietaryMarker({super.key, required this.dietary});

  final DietaryPreference dietary;

  @override
  Widget build(BuildContext context) {
    final color = switch (dietary) {
      DietaryPreference.veg || DietaryPreference.jain => AppColors.veg,
      DietaryPreference.nonVeg => AppColors.nonVeg,
      DietaryPreference.egg => AppColors.egg,
    };

    return Semantics(
      label: dietary.label,
      child: Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.4),
          borderRadius: BorderRadius.circular(3.5),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/theme/app_theme.dart';
import 'package:swiggy_stay/core/widgets/pass_card.dart';
import 'package:swiggy_stay/features/meal_pass/domain/models/meal_pass.dart';

void main() {
  testWidgets(
    'PassCard displays credits, tier equivalents, and rollover rule',
    (tester) async {
      final pass = MealPass(
        id: 'p1',
        userId: 'u1',
        planId: 'starter',
        planName: 'Starter',
        totalHalfUnits: 20,
        remainingHalfUnits: 15, // 7.5 credits
        reservedHalfUnits: 0,
        validFrom: DateTime(2026, 12, 1),
        validUntil: DateTime(2026, 12, 31),
        renewalDate: DateTime(2026, 12, 31),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: PassCard(pass: pass)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7.5'), findsOneWidget);
      expect(
        find.text('About 7 standard or 5 high-protein meals'),
        findsOneWidget,
      );
      expect(find.textContaining('Max 2 unused credits'), findsOneWidget);
    },
  );
}

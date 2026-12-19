import 'package:flutter_test/flutter_test.dart';
import 'package:swiggy_stay/core/config/meal_tiers.dart';
import 'package:swiggy_stay/features/schedule/domain/models/scheduled_meal.dart';
import 'package:swiggy_stay/features/voice/domain/models/voice_intent.dart';
import 'package:swiggy_stay/features/voice/domain/services/rule_based_intent_parser.dart';

void main() {
  const parser = RuleBasedIntentParser();

  test('parses Hinglish credit check', () {
    final intent = parser.parse('kitni meals bachi hain');
    expect(intent.type, VoiceIntentType.checkCredits);
    expect(intent.isHinglish, isTrue);
    expect(intent.requiresConfirmation, isFalse);
  });

  test('parses Hinglish high-protein discovery intents', () {
    final i1 = parser.parse('high protein lunch dikhao');
    expect(i1.type, VoiceIntentType.showHighProtein);
    expect(i1.tierFilter, MealTier.highProtein);
    expect(i1.slot, MealSlotType.lunch);

    final i2 = parser.parse('protein wale meals dikhao');
    expect(i2.type, VoiceIntentType.showHighProtein);
    expect(i2.tierFilter, MealTier.highProtein);
    expect(i2.isHinglish, isTrue);
  });

  test(
    'parses Hinglish schedule high-protein dinner with confirmation gate',
    () {
      final intent = parser.parse('kal ka dinner high protein schedule karo');
      expect(intent.type, VoiceIntentType.scheduleMeal);
      expect(intent.tierFilter, MealTier.highProtein);
      expect(intent.slot, MealSlotType.dinner);
      expect(intent.dayOffset, 1);
      expect(intent.requiresConfirmation, isTrue);
    },
  );

  test('parses English low-carb query and order confirmation', () {
    final lowCarb = parser.parse('show low carb options for dinner');
    expect(lowCarb.type, VoiceIntentType.showHighProtein);
    expect(lowCarb.isLowCarbQuery, isTrue);
    expect(lowCarb.slot, MealSlotType.dinner);

    final order = parser.parse('order a high protein lunch from MacroBox');
    expect(order.type, VoiceIntentType.orderMeal);
    expect(order.tierFilter, MealTier.highProtein);
    expect(order.kitchenQuery, 'macrobox');
    expect(order.requiresConfirmation, isTrue);
  });

  test('parses destructive intents (skip & pause) with confirmation', () {
    final skip = parser.parse('skip my dinner today');
    expect(skip.type, VoiceIntentType.skipMeal);
    expect(skip.slot, MealSlotType.dinner);
    expect(skip.requiresConfirmation, isTrue);

    final pause = parser.parse('pause my pass this weekend');
    expect(pause.type, VoiceIntentType.pausePass);
    expect(pause.requiresConfirmation, isTrue);
  });
}

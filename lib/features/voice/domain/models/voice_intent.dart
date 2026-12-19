import '../../../../core/config/meal_tiers.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../../../schedule/domain/models/scheduled_meal.dart';

enum VoiceIntentType {
  orderMeal,
  showMenu,
  checkCredits,
  scheduleMeal,
  skipMeal,
  pausePass,
  showHighProtein,
  unknown,
}

/// Typed voice intent produced by any `IntentParser` (rule-based default or
/// future LLM backend).
class VoiceIntent {
  const VoiceIntent({
    required this.type,
    required this.rawUtterance,
    this.kitchenQuery,
    this.slot,
    this.dayOffset,
    this.hour,
    this.tierFilter,
    this.dietaryFilter,
    this.isLowCarbQuery = false,
    this.requiresConfirmation = false,
    this.isHinglish = false,
  });

  final VoiceIntentType type;
  final String rawUtterance;
  final String? kitchenQuery;
  final MealSlotType? slot;

  /// `0` = today, `1` = tomorrow, `2` = weekend / upcoming.
  final int? dayOffset;
  final int? hour;
  final MealTier? tierFilter;
  final DietaryPreference? dietaryFilter;
  final bool isLowCarbQuery;
  final bool requiresConfirmation;
  final bool isHinglish;
}

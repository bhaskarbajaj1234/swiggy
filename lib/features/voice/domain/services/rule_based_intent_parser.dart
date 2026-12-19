import '../../../../core/config/meal_tiers.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../../../schedule/domain/models/scheduled_meal.dart';
import '../models/voice_intent.dart';
import 'intent_parser.dart';

/// Deterministic English + Hinglish rule-based intent parser supporting
/// meal tiers (Standard / High-Protein Low-Carb) and confirmation gating
/// for destructive or credit-consuming actions.
class RuleBasedIntentParser implements IntentParser {
  const RuleBasedIntentParser();

  @override
  VoiceIntent parse(String utterance) {
    final raw = utterance.trim();
    final text = raw.toLowerCase();

    if (text.isEmpty) {
      return VoiceIntent(type: VoiceIntentType.unknown, rawUtterance: raw);
    }

    final isHinglish = _containsAny(text, const [
      'kal',
      'aaj',
      'karo',
      'dikhao',
      'kitni',
      'kitne',
      'bachi',
      'bache',
      'wale',
      'wala',
      'raat',
      'dopahar',
      'khana',
      'mera',
      'meri',
    ]);

    final tierFilter = _detectTier(text);
    final dietaryFilter = _detectDietary(text);
    final isLowCarb = _containsAny(text, const [
      'low carb',
      'low-carb',
      'keto',
    ]);
    final slot = _detectSlot(text);
    final dayOffset = _detectDayOffset(text);
    final hour = _detectHour(text) ?? slot?.defaultHour;
    final kitchenQuery = _detectKitchen(text);

    // 1. Check remaining credits
    if (_containsAny(text, const [
      'how many meals',
      'meals left',
      'credits left',
      'credit balance',
      'balance',
      'kitni meals',
      'kitne meals',
      'kitni meal',
      'bachi hain',
      'bache hain',
      'bachi hai',
    ])) {
      return VoiceIntent(
        type: VoiceIntentType.checkCredits,
        rawUtterance: raw,
        isHinglish: isHinglish,
      );
    }

    // 2. Pause pass (destructive/state-changing -> requires confirmation)
    if (_containsAny(text, const [
      'pause',
      'hold my pass',
      'band karo',
      'rok',
    ])) {
      return VoiceIntent(
        type: VoiceIntentType.pausePass,
        rawUtterance: raw,
        dayOffset: _containsAny(text, const ['weekend', 'saturday', 'sunday'])
            ? 2
            : 1,
        requiresConfirmation: true,
        isHinglish: isHinglish,
      );
    }

    // 3. Skip meal (destructive -> requires confirmation)
    if (_containsAny(text, const ['skip', 'cancel my', 'mat bhejo', 'hatao'])) {
      return VoiceIntent(
        type: VoiceIntentType.skipMeal,
        rawUtterance: raw,
        slot: slot ?? MealSlotType.dinner,
        dayOffset: dayOffset ?? 0,
        requiresConfirmation: true,
        isHinglish: isHinglish,
      );
    }

    // 4. Schedule meal (reserves credits -> requires confirmation)
    if (_containsAny(text, const ['schedule', 'plan my', 'book for'])) {
      return VoiceIntent(
        type: VoiceIntentType.scheduleMeal,
        rawUtterance: raw,
        kitchenQuery: kitchenQuery,
        slot: slot ?? MealSlotType.dinner,
        dayOffset: dayOffset ?? 1,
        hour: hour ?? (slot ?? MealSlotType.dinner).defaultHour,
        tierFilter: tierFilter,
        dietaryFilter: dietaryFilter,
        isLowCarbQuery: isLowCarb,
        requiresConfirmation: true,
        isHinglish: isHinglish,
      );
    }

    // 5. High-protein / low-carb discovery ("high protein lunch dikhao",
    //    "protein wale meals dikhao", "show low carb options for dinner")
    final wantsProteinOrLowCarb =
        tierFilter == MealTier.highProtein || isLowCarb;
    final isShowQuery = _containsAny(text, const [
      'show',
      'dikhao',
      'dikha',
      'options',
      'what',
      'menu',
      'kya hai',
      'suggest',
      'find',
    ]);
    final isOrderVerb = _containsAny(text, const [
      'order',
      'mangao',
      'bhejo',
      'get me',
      'buy',
      'lagao',
    ]);

    if (wantsProteinOrLowCarb && (isShowQuery || !isOrderVerb)) {
      return VoiceIntent(
        type: VoiceIntentType.showHighProtein,
        rawUtterance: raw,
        slot: slot,
        dayOffset: dayOffset ?? 0,
        tierFilter: MealTier.highProtein,
        dietaryFilter: dietaryFilter,
        isLowCarbQuery: isLowCarb,
        isHinglish: isHinglish,
      );
    }

    // 6. Order meal (paid via credits -> ALWAYS confirm!)
    if (isOrderVerb) {
      return VoiceIntent(
        type: VoiceIntentType.orderMeal,
        rawUtterance: raw,
        kitchenQuery: kitchenQuery,
        slot: slot ?? MealSlotType.lunch,
        dayOffset: dayOffset ?? 0,
        tierFilter: tierFilter,
        dietaryFilter: dietaryFilter,
        isLowCarbQuery: isLowCarb,
        requiresConfirmation: true,
        isHinglish: isHinglish,
      );
    }

    // 7. Menu browsing
    if (isShowQuery) {
      return VoiceIntent(
        type: VoiceIntentType.showMenu,
        rawUtterance: raw,
        kitchenQuery: kitchenQuery,
        slot: slot ?? MealSlotType.dinner,
        dayOffset: dayOffset ?? 0,
        tierFilter: tierFilter,
        dietaryFilter: dietaryFilter,
        isHinglish: isHinglish,
      );
    }

    return VoiceIntent(
      type: VoiceIntentType.unknown,
      rawUtterance: raw,
      isHinglish: isHinglish,
    );
  }

  MealTier? _detectTier(String text) {
    if (_containsAny(text, const [
      'high protein',
      'high-protein',
      'protein',
      'low carb',
      'low-carb',
      'gym meal',
      'keto',
    ])) {
      return MealTier.highProtein;
    }
    if (_containsAny(text, const ['standard', 'regular', 'normal meal'])) {
      return MealTier.standard;
    }
    return null;
  }

  DietaryPreference? _detectDietary(String text) {
    if (_containsAny(text, const ['jain'])) return DietaryPreference.jain;
    if (_containsAny(text, const ['non veg', 'non-veg', 'chicken', 'fish'])) {
      return DietaryPreference.nonVeg;
    }
    if (_containsAny(text, const ['egg', 'anda'])) return DietaryPreference.egg;
    if (_containsAny(text, const ['veg', 'paneer', 'soya'])) {
      return DietaryPreference.veg;
    }
    return null;
  }

  MealSlotType? _detectSlot(String text) {
    if (_containsAny(text, const ['breakfast', 'nashta', 'subah'])) {
      return MealSlotType.breakfast;
    }
    if (_containsAny(text, const ['lunch', 'dopahar'])) {
      return MealSlotType.lunch;
    }
    if (_containsAny(text, const ['dinner', 'tonight', 'raat'])) {
      return MealSlotType.dinner;
    }
    return null;
  }

  int? _detectDayOffset(String text) {
    if (_containsAny(text, const ['tomorrow', 'kal'])) return 1;
    if (_containsAny(text, const ['today', 'tonight', 'aaj'])) return 0;
    if (_containsAny(text, const ['weekend'])) return 2;
    return null;
  }

  int? _detectHour(String text) {
    final match = RegExp(r'\bat\s+(\d{1,2})\b').firstMatch(text);
    if (match != null) {
      final rawHour = int.tryParse(match.group(1) ?? '');
      if (rawHour != null) {
        if (rawHour >= 1 && rawHour <= 11 && text.contains('dinner')) {
          return rawHour + 12;
        }
        if (rawHour >= 0 && rawHour <= 23) return rawHour;
      }
    }
    return null;
  }

  String? _detectKitchen(String text) {
    final known = [
      'macrobox',
      'protein republic',
      'clean fuel',
      'tandoor',
      'millet',
      'gharana',
      'south spice',
      'curry craft',
    ];
    for (final name in known) {
      if (text.contains(name)) return name;
    }
    final fromMatch = RegExp(r'from\s+([a-z\s&]+)$').firstMatch(text);
    if (fromMatch != null) {
      final candidate = fromMatch.group(1)?.trim();
      if (candidate != null && candidate.length >= 3) return candidate;
    }
    return null;
  }

  bool _containsAny(String text, List<String> phrases) =>
      phrases.any(text.contains);
}

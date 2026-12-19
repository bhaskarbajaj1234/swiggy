import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/logger/app_logger.dart';
import '../../../../core/utils/formatters.dart';
import '../../../kitchens/domain/models/kitchen.dart';
import '../../../kitchens/domain/repositories/kitchen_repository.dart';
import '../../../meal_pass/domain/models/meal_pass.dart';
import '../../../meal_pass/domain/services/pass_redemption_service.dart';
import '../../../orders/domain/repositories/order_repository.dart';
import '../../../schedule/domain/models/scheduled_meal.dart';
import '../../../schedule/domain/services/schedule_service.dart';
import '../models/voice_intent.dart';
import 'intent_parser.dart';

enum VoiceActionStatus { info, needsConfirmation, completed, error }

class VoiceReply {
  const VoiceReply({
    required this.spokenText,
    required this.intent,
    required this.status,
    this.matchedMeals = const [],
    this.pendingActionLabel,
    this.pendingCreditCostHalfUnits,
    this.onConfirm,
  });

  final String spokenText;
  final VoiceIntent intent;
  final VoiceActionStatus status;
  final List<MenuItem> matchedMeals;
  final String? pendingActionLabel;
  final int? pendingCreditCostHalfUnits;
  final Future<VoiceReply> Function()? onConfirm;
}

/// Orchestrates STT, typed `IntentParser`, spoken TTS replies, and mandatory
/// confirmation before executing any credit-spending or destructive action.
class VoiceAssistantService {
  VoiceAssistantService({
    required this.intentParser,
    required this.kitchenRepository,
    required this.passService,
    required this.orderRepository,
    required this.scheduleService,
  });

  final IntentParser intentParser;
  final KitchenRepository kitchenRepository;
  final PassRedemptionService passService;
  final OrderRepository orderRepository;
  final ScheduleService scheduleService;

  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _sttInitialized = false;

  Future<bool> startListening({
    required void Function(String words) onResult,
    String localeId = 'en_IN',
  }) async {
    try {
      if (!_sttInitialized) {
        _sttInitialized = await _stt.initialize(
          onError: (e) => AppLogger.warn('VoiceSTT', e.errorMsg),
        );
      }
      if (!_sttInitialized) return false;
      await _stt.listen(
        onResult: (r) => onResult(r.recognizedWords),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          localeId: localeId,
        ),
      );
      return true;
    } catch (e) {
      AppLogger.warn('VoiceSTT', 'Unavailable: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_stt.isListening) await _stt.stop();
    } catch (_) {}
  }

  Future<void> speak(String text) async {
    try {
      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.48);
      await _tts.speak(text);
    } catch (e) {
      AppLogger.warn('VoiceTTS', 'Speech skipped: $e');
    }
  }

  Future<VoiceReply> handleUtterance({
    required String utterance,
    required String userId,
    required String addressId,
    required String addressLabel,
    required MealPass? pass,
    required List<ScheduledMeal> scheduledMeals,
  }) async {
    final intent = intentParser.parse(utterance);

    switch (intent.type) {
      case VoiceIntentType.checkCredits:
        if (pass == null) {
          return VoiceReply(
            spokenText: intent.isHinglish
                ? 'Abhi koi active Meal Pass nahi hai. Pass tab se plan choose karo.'
                : 'You do not have an active Meal Pass yet. Pick a plan from the Pass tab.',
            intent: intent,
            status: VoiceActionStatus.info,
          );
        }
        final credits = Formatters.creditsFromHalfUnits(
          pass.availableHalfUnits,
        );
        final msg = intent.isHinglish
            ? 'Aapke paas $credits credits bache hain — lagbhag ${pass.standardMealsAffordable} standard ya ${pass.highProteinMealsAffordable} high-protein meals.'
            : 'You have $credits credits left — about ${pass.standardMealsAffordable} standard or ${pass.highProteinMealsAffordable} high-protein meals.';
        return VoiceReply(
          spokenText: msg,
          intent: intent,
          status: VoiceActionStatus.info,
        );

      case VoiceIntentType.showHighProtein:
        final res = await kitchenRepository.searchMenuItems(
          addressId: addressId,
          query: '',
          vegOnly: false,
        );
        final allItems = res.dataOrNull ?? const [];
        var matches = allItems.where((m) => m.isHighProtein).toList();
        if (intent.dietaryFilter != null) {
          matches = matches
              .where((m) => m.dietaryTag == intent.dietaryFilter)
              .toList();
        }
        matches.sort(
          (a, b) => (b.nutrition?.proteinGrams ?? 0).compareTo(
            a.nutrition?.proteinGrams ?? 0,
          ),
        );
        final top = matches.take(4).toList();
        final topNames = top.take(2).map((m) => m.name).join(' and ');
        final msg = top.isEmpty
            ? 'No High-Protein Low-Carb meals match that filter right now.'
            : intent.isHinglish
            ? '${top.length} high-protein low-carb options mile hain. Top picks: $topNames. Har meal 1.5 credits ka hai.'
            : 'Found ${top.length} High-Protein Low-Carb meals. Top picks: $topNames. Each costs 1.5 credits.';
        return VoiceReply(
          spokenText: msg,
          intent: intent,
          status: VoiceActionStatus.info,
          matchedMeals: top,
        );

      case VoiceIntentType.showMenu:
        final query = intent.kitchenQuery ?? '';
        final res = await kitchenRepository.searchMenuItems(
          addressId: addressId,
          query: query,
        );
        final items = (res.dataOrNull ?? const []).take(4).toList();
        final summary = items.take(2).map((m) => m.name).join(' and ');
        final msg = items.isEmpty
            ? 'I could not find menu items matching "$query".'
            : 'Tonight you can pick from $summary and ${items.length > 2 ? items.length - 2 : 0} more meals.';
        return VoiceReply(
          spokenText: msg,
          intent: intent,
          status: VoiceActionStatus.info,
          matchedMeals: items,
        );

      case VoiceIntentType.orderMeal:
        final item = await _resolveBestItem(
          addressId: addressId,
          intent: intent,
        );
        if (item == null) {
          return VoiceReply(
            spokenText: 'I could not match a meal from that request. Try naming a kitchen or say "high protein lunch".',
            intent: intent,
            status: VoiceActionStatus.error,
          );
        }
        final costLabel = Formatters.creditsWord(item.creditHalfUnits);
        final tierLine = item.isHighProtein
            ? ' This is a High-Protein Low-Carb meal, so it uses $costLabel instead of 1.'
            : ' This uses $costLabel.';
        return VoiceReply(
          spokenText:
              'Confirm ordering ${item.name} from ${item.kitchenName}?$tierLine ₹0 to pay now.',
          intent: intent,
          status: VoiceActionStatus.needsConfirmation,
          matchedMeals: [item],
          pendingActionLabel: 'Order · $costLabel',
          pendingCreditCostHalfUnits: item.creditHalfUnits,
          onConfirm: () async {
            final placed = await orderRepository.placeOrderWithPass(
              userId: userId,
              addressId: addressId,
              addressLabel: addressLabel,
              item: item,
            );
            return placed.fold(
              onSuccess: (order) => VoiceReply(
                spokenText:
                    'Done! Ordered ${order.itemName} (${order.id}). Paid via Meal Pass.',
                intent: intent,
                status: VoiceActionStatus.completed,
              ),
              onFailure: (f) => VoiceReply(
                spokenText: f.message,
                intent: intent,
                status: VoiceActionStatus.error,
              ),
            );
          },
        );

      case VoiceIntentType.scheduleMeal:
        final item = await _resolveBestItem(
          addressId: addressId,
          intent: intent,
        );
        if (item == null) {
          return VoiceReply(
            spokenText: 'I could not find a meal to schedule. Try "schedule high protein dinner tomorrow".',
            intent: intent,
            status: VoiceActionStatus.error,
          );
        }
        final dayOffset = intent.dayOffset ?? 1;
        final slot = intent.slot ?? MealSlotType.dinner;
        final hour = intent.hour ?? slot.defaultHour;
        final now = DateTime.now();
        final scheduledAt = DateTime(
          now.year,
          now.month,
          now.day + dayOffset,
          hour,
          0,
        );
        final dayLabel = Formatters.relativeDay(scheduledAt);
        final costLabel = Formatters.creditsWord(item.creditHalfUnits);
        return VoiceReply(
          spokenText: intent.isHinglish
              ? '$dayLabel ${slot.label.toLowerCase()} ke liye ${item.name} schedule karoon? $costLabel reserve honge (${item.isHighProtein ? "High-Protein" : "Standard"}).'
              : 'Schedule ${item.name} for $dayLabel ${slot.label.toLowerCase()} at ${Formatters.timeHm(scheduledAt)}? This reserves $costLabel.',
          intent: intent,
          status: VoiceActionStatus.needsConfirmation,
          matchedMeals: [item],
          pendingActionLabel: 'Reserve $costLabel',
          pendingCreditCostHalfUnits: item.creditHalfUnits,
          onConfirm: () async {
            final res = await scheduleService.scheduleMeal(
              userId: userId,
              scheduledAt: scheduledAt,
              slot: slot,
              item: item,
            );
            return res.fold(
              onSuccess: (_) => VoiceReply(
                spokenText:
                    'Scheduled ${item.name} for $dayLabel ${slot.label.toLowerCase()}. You will get a reminder the evening before.',
                intent: intent,
                status: VoiceActionStatus.completed,
              ),
              onFailure: (f) => VoiceReply(
                spokenText: f.message,
                intent: intent,
                status: VoiceActionStatus.error,
              ),
            );
          },
        );

      case VoiceIntentType.skipMeal:
        final targetSlot = intent.slot ?? MealSlotType.dinner;
        final targetMeal = scheduledMeals
            .where(
              (m) =>
                  m.status == ScheduledMealStatus.scheduled &&
                  m.slot == targetSlot,
            )
            .firstOrNull;
        if (targetMeal == null) {
          return VoiceReply(
            spokenText:
                'You have no upcoming ${targetSlot.label.toLowerCase()} scheduled to skip.',
            intent: intent,
            status: VoiceActionStatus.info,
          );
        }
        final releaseLabel = Formatters.creditsWord(
          targetMeal.reservedHalfUnits,
        );
        return VoiceReply(
          spokenText:
              'Skip ${targetMeal.itemName} (${targetMeal.slot.label}) and release $releaseLabel back to your pass?',
          intent: intent,
          status: VoiceActionStatus.needsConfirmation,
          pendingActionLabel: 'Skip & release $releaseLabel',
          onConfirm: () async {
            final res = await scheduleService.skipMeal(
              userId: userId,
              meal: targetMeal,
            );
            return res.fold(
              onSuccess: (_) => VoiceReply(
                spokenText:
                    'Skipped ${targetMeal.itemName}. $releaseLabel released back to your wallet.',
                intent: intent,
                status: VoiceActionStatus.completed,
              ),
              onFailure: (f) => VoiceReply(
                spokenText: f.message,
                intent: intent,
                status: VoiceActionStatus.error,
              ),
            );
          },
        );

      case VoiceIntentType.pausePass:
        final pauseUntil = DateTime.now().add(
          Duration(days: intent.dayOffset ?? 2),
        );
        return VoiceReply(
          spokenText:
              'Pause your Meal Pass until ${Formatters.shortDate(pauseUntil)}? No scheduled meals will auto-place during the pause.',
          intent: intent,
          status: VoiceActionStatus.needsConfirmation,
          pendingActionLabel: 'Pause pass',
          onConfirm: () async {
            final res = await passService.pausePass(
              userId: userId,
              pauseUntil: pauseUntil,
            );
            return res.fold(
              onSuccess: (_) => VoiceReply(
                spokenText:
                    'Your Meal Pass is paused until ${Formatters.shortDate(pauseUntil)}.',
                intent: intent,
                status: VoiceActionStatus.completed,
              ),
              onFailure: (f) => VoiceReply(
                spokenText: f.message,
                intent: intent,
                status: VoiceActionStatus.error,
              ),
            );
          },
        );

      case VoiceIntentType.unknown:
        return VoiceReply(
          spokenText:
              'Try asking: "kitni meals bachi hain", "high protein lunch dikhao", '
              '"order lunch from MacroBox", or "schedule dinner tomorrow at 8".',
          intent: intent,
          status: VoiceActionStatus.info,
        );
    }
  }

  Future<MenuItem?> _resolveBestItem({
    required String addressId,
    required VoiceIntent intent,
  }) async {
    final kitchensRes = await kitchenRepository.discoverKitchens(
      addressId: addressId,
    );
    final kitchens = kitchensRes.dataOrNull ?? const [];

    List<MenuItem> candidates = [];
    if (intent.kitchenQuery != null && intent.kitchenQuery!.isNotEmpty) {
      final q = intent.kitchenQuery!.toLowerCase();
      final matchedKitchen = kitchens
          .where((k) => k.name.toLowerCase().contains(q))
          .firstOrNull;
      if (matchedKitchen != null) {
        final menuRes = await kitchenRepository.getKitchenMenu(
          kitchenId: matchedKitchen.id,
          kitchenName: matchedKitchen.name,
        );
        candidates = menuRes.dataOrNull ?? const [];
      }
    }

    if (candidates.isEmpty) {
      final searchRes = await kitchenRepository.searchMenuItems(
        addressId: addressId,
        query: '',
      );
      candidates = searchRes.dataOrNull ?? const [];
    }

    if (intent.tierFilter == MealTier.highProtein || intent.isLowCarbQuery) {
      final hp = candidates.where((m) => m.isHighProtein).toList();
      if (hp.isNotEmpty) candidates = hp;
    } else if (intent.tierFilter == MealTier.standard) {
      final std = candidates.where((m) => !m.isHighProtein).toList();
      if (std.isNotEmpty) candidates = std;
    }

    if (intent.dietaryFilter != null) {
      final diet = candidates
          .where((m) => m.dietaryTag == intent.dietaryFilter)
          .toList();
      if (diet.isNotEmpty) candidates = diet;
    }

    return candidates.firstOrNull;
  }
}

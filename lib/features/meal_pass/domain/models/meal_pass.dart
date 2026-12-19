import '../../../../core/config/meal_tiers.dart';

enum PassTransactionType {
  purchase,
  boost,
  redemption,
  reservation,
  release,
  rollover,
  refund,
}

class PassTransaction {
  const PassTransaction({
    required this.id,
    required this.passId,
    required this.type,
    required this.deltaHalfUnits,
    required this.description,
    required this.createdAt,
    this.mealTier,
    this.referenceId,
  });

  final String id;
  final String passId;
  final PassTransactionType type;

  /// Positive adds credits; negative deducts/reserves credits.
  final int deltaHalfUnits;
  final String description;
  final DateTime createdAt;
  final MealTier? mealTier;
  final String? referenceId;
}

class MealPass {
  const MealPass({
    required this.id,
    required this.userId,
    required this.planId,
    required this.planName,
    required this.totalHalfUnits,
    required this.remainingHalfUnits,
    required this.reservedHalfUnits,
    required this.validFrom,
    required this.validUntil,
    required this.renewalDate,
    this.rolloverHalfUnits = 0,
    this.isPaused = false,
    this.pauseUntil,
  });

  final String id;
  final String userId;
  final String planId;
  final String planName;
  final int totalHalfUnits;
  final int remainingHalfUnits;
  final int reservedHalfUnits;
  final DateTime validFrom;
  final DateTime validUntil;
  final DateTime renewalDate;
  final int rolloverHalfUnits;
  final bool isPaused;
  final DateTime? pauseUntil;

  /// Credits actually spendable right now (excluding scheduled reservations).
  int get availableHalfUnits =>
      (remainingHalfUnits - reservedHalfUnits).clamp(0, totalHalfUnits + 200);

  /// Integer number of Standard meals (1.0 credit each) currently affordable.
  int get standardMealsAffordable =>
      availableHalfUnits ~/ MealTierRules.standard.creditHalfUnits;

  /// Integer number of High-Protein meals (1.5 credits each) currently affordable.
  int get highProteinMealsAffordable =>
      availableHalfUnits ~/ MealTierRules.highProtein.creditHalfUnits;

  bool get isExpired => DateTime.now().isAfter(validUntil);

  bool canAfford(MealTier tier) =>
      availableHalfUnits >= MealTierRules.configFor(tier).creditHalfUnits;

  MealPass copyWith({
    String? planId,
    String? planName,
    int? totalHalfUnits,
    int? remainingHalfUnits,
    int? reservedHalfUnits,
    DateTime? validFrom,
    DateTime? validUntil,
    DateTime? renewalDate,
    int? rolloverHalfUnits,
    bool? isPaused,
    DateTime? pauseUntil,
    bool clearPauseUntil = false,
  }) => MealPass(
    id: id,
    userId: userId,
    planId: planId ?? this.planId,
    planName: planName ?? this.planName,
    totalHalfUnits: totalHalfUnits ?? this.totalHalfUnits,
    remainingHalfUnits: remainingHalfUnits ?? this.remainingHalfUnits,
    reservedHalfUnits: reservedHalfUnits ?? this.reservedHalfUnits,
    validFrom: validFrom ?? this.validFrom,
    validUntil: validUntil ?? this.validUntil,
    renewalDate: renewalDate ?? this.renewalDate,
    rolloverHalfUnits: rolloverHalfUnits ?? this.rolloverHalfUnits,
    isPaused: isPaused ?? this.isPaused,
    pauseUntil: clearPauseUntil ? null : (pauseUntil ?? this.pauseUntil),
  );
}

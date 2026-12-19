import '../../../../core/config/meal_tiers.dart';

enum MealSlotType {
  breakfast,
  lunch,
  dinner;

  String get label => switch (this) {
    MealSlotType.breakfast => 'Breakfast',
    MealSlotType.lunch => 'Lunch',
    MealSlotType.dinner => 'Dinner',
  };

  int get defaultHour => switch (this) {
    MealSlotType.breakfast => 8,
    MealSlotType.lunch => 13,
    MealSlotType.dinner => 20,
  };

  String get code => name;

  static MealSlotType fromCode(String code) => switch (code) {
    'breakfast' => MealSlotType.breakfast,
    'lunch' => MealSlotType.lunch,
    _ => MealSlotType.dinner,
  };
}

enum ScheduledMealStatus {
  scheduled,
  paused,
  skipped,
  placed;

  String get label => switch (this) {
    ScheduledMealStatus.scheduled => 'Scheduled',
    ScheduledMealStatus.paused => 'Paused',
    ScheduledMealStatus.skipped => 'Skipped',
    ScheduledMealStatus.placed => 'Auto-placed',
  };

  static ScheduledMealStatus fromCode(String code) => switch (code) {
    'paused' => ScheduledMealStatus.paused,
    'skipped' => ScheduledMealStatus.skipped,
    'placed' => ScheduledMealStatus.placed,
    _ => ScheduledMealStatus.scheduled,
  };
}

class ScheduledMeal {
  const ScheduledMeal({
    required this.id,
    required this.userId,
    required this.dateKey,
    required this.slot,
    required this.scheduledAt,
    required this.kitchenId,
    required this.kitchenName,
    required this.itemId,
    required this.itemName,
    required this.tier,
    required this.reservedHalfUnits,
    required this.proteinGrams,
    required this.status,
  });

  final String id;
  final String userId;

  /// ISO date key `yyyy-MM-dd`.
  final String dateKey;
  final MealSlotType slot;
  final DateTime scheduledAt;
  final String kitchenId;
  final String kitchenName;
  final String itemId;
  final String itemName;
  final MealTier tier;
  final int reservedHalfUnits;
  final double proteinGrams;
  final ScheduledMealStatus status;

  ScheduledMeal copyWith({
    DateTime? scheduledAt,
    String? kitchenId,
    String? kitchenName,
    String? itemId,
    String? itemName,
    MealTier? tier,
    int? reservedHalfUnits,
    double? proteinGrams,
    ScheduledMealStatus? status,
  }) => ScheduledMeal(
    id: id,
    userId: userId,
    dateKey: dateKey,
    slot: slot,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    kitchenId: kitchenId ?? this.kitchenId,
    kitchenName: kitchenName ?? this.kitchenName,
    itemId: itemId ?? this.itemId,
    itemName: itemName ?? this.itemName,
    tier: tier ?? this.tier,
    reservedHalfUnits: reservedHalfUnits ?? this.reservedHalfUnits,
    proteinGrams: proteinGrams ?? this.proteinGrams,
    status: status ?? this.status,
  );
}

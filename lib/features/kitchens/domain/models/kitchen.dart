import '../../../../core/config/meal_tiers.dart';
import '../../../auth/domain/models/user_profile.dart';
import 'nutrition_info.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.kitchenId,
    required this.kitchenName,
    required this.name,
    required this.description,
    required this.priceInr,
    required this.dietaryTag,
    required this.category,
    required this.isAvailable,
    required this.availableQty,
    this.nutrition,
  });

  final String id;
  final String kitchenId;
  final String kitchenName;
  final String name;
  final String description;
  final int priceInr;
  final DietaryPreference dietaryTag;
  final String category;
  final bool isAvailable;
  final int availableQty;

  /// Merged from `NutritionCatalog` overlay; may be null if not yet declared.
  final NutritionInfo? nutrition;

  /// Effective tier verified against `MealTierRules` thresholds.
  MealTier get tier => nutrition?.effectiveTier ?? MealTier.standard;

  bool get isHighProtein => tier == MealTier.highProtein;

  int get creditHalfUnits => MealTierRules.configFor(tier).creditHalfUnits;

  double get creditsCost => MealTierRules.configFor(tier).credits;

  MenuItem copyWith({
    String? name,
    String? description,
    int? priceInr,
    DietaryPreference? dietaryTag,
    String? category,
    bool? isAvailable,
    int? availableQty,
    NutritionInfo? nutrition,
  }) => MenuItem(
    id: id,
    kitchenId: kitchenId,
    kitchenName: kitchenName,
    name: name ?? this.name,
    description: description ?? this.description,
    priceInr: priceInr ?? this.priceInr,
    dietaryTag: dietaryTag ?? this.dietaryTag,
    category: category ?? this.category,
    isAvailable: isAvailable ?? this.isAvailable,
    availableQty: availableQty ?? this.availableQty,
    nutrition: nutrition ?? this.nutrition,
  );
}

class Kitchen {
  const Kitchen({
    required this.id,
    required this.name,
    required this.area,
    required this.cuisines,
    required this.rating,
    required this.etaMinutes,
    required this.fixedMealPriceInr,
    required this.isVegOnly,
    required this.isOpen,
    required this.distanceKm,
    this.highProteinCount = 0,
    this.cutOffTime = '11:30 AM / 7:30 PM',
  });

  final String id;
  final String name;
  final String area;
  final List<String> cuisines;
  final double rating;
  final int etaMinutes;
  final int fixedMealPriceInr;
  final bool isVegOnly;
  final bool isOpen;
  final double distanceKm;
  final int highProteinCount;
  final String cutOffTime;

  bool get hasHighProtein => highProteinCount > 0;

  Kitchen copyWith({int? highProteinCount}) => Kitchen(
    id: id,
    name: name,
    area: area,
    cuisines: cuisines,
    rating: rating,
    etaMinutes: etaMinutes,
    fixedMealPriceInr: fixedMealPriceInr,
    isVegOnly: isVegOnly,
    isOpen: isOpen,
    distanceKm: distanceKm,
    highProteinCount: highProteinCount ?? this.highProteinCount,
    cutOffTime: cutOffTime,
  );
}

/// Configurable Meal Pass plans and add-on packs.
class PassPlan {
  const PassPlan({
    required this.id,
    required this.name,
    required this.tagline,
    required this.baseMeals,
    required this.priceInr,
    required this.validityDays,
    this.isPopular = false,
  });

  final String id;
  final String name;
  final String tagline;

  /// Number of standard-equivalent meal credits included.
  final int baseMeals;

  /// Price in INR.
  final int priceInr;

  /// Pass validity in calendar days from purchase/renewal.
  final int validityDays;

  final bool isPopular;

  /// Stored in integer half-credit units (1 meal credit = 2 half-units).
  int get creditHalfUnits => baseMeals * 2;

  int get effectivePerStandardMealInr => (priceInr / baseMeals).round();
}

class ProteinBoostPack {
  const ProteinBoostPack({
    required this.id,
    required this.name,
    required this.description,
    required this.bonusCredits,
    required this.priceInr,
  });

  final String id;
  final String name;
  final String description;
  final int bonusCredits;
  final int priceInr;

  int get creditHalfUnits => bonusCredits * 2;
}

class PassCatalog {
  const PassCatalog._();

  /// Maximum unused credits that roll over on renewal (2 credits = 4 half-units).
  static const int maxRolloverCredits = 2;
  static const int maxRolloverHalfUnits = maxRolloverCredits * 2;

  static const int standardMealEquivalentInr = 150;
  static const int highProteinMealEquivalentInr = 220;

  static const List<PassPlan> plans = [
    PassPlan(
      id: 'starter',
      name: 'Starter',
      tagline: 'Light schedule — ideal for weekday lunches',
      baseMeals: 10,
      priceInr: 2000,
      validityDays: 30,
    ),
    PassPlan(
      id: 'plus',
      name: 'Plus',
      tagline: 'Most hostelers pick this for lunch + dinner',
      baseMeals: 20,
      priceInr: 3800,
      validityDays: 30,
      isPopular: true,
    ),
    PassPlan(
      id: 'pro',
      name: 'Pro',
      tagline: 'Full-month cover with lowest per-meal rate',
      baseMeals: 30,
      priceInr: 5400,
      validityDays: 30,
    ),
  ];

  static const ProteinBoostPack proteinBoost = ProteinBoostPack(
    id: 'protein_boost_5',
    name: 'Protein Boost',
    description: '+5 credits anytime — unlocks ~3 extra High-Protein meals.',
    bonusCredits: 5,
    priceInr: 700,
  );

  static PassPlan findById(String id) {
    return plans.firstWhere((plan) => plan.id == id, orElse: () => plans.first);
  }
}

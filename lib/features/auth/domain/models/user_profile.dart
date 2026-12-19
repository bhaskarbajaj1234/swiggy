enum UserRole { student, kitchen }

enum DietaryPreference {
  veg,
  nonVeg,
  egg,
  jain;

  String get label => switch (this) {
    DietaryPreference.veg => 'Veg',
    DietaryPreference.nonVeg => 'Non-Veg',
    DietaryPreference.egg => 'Eggetarian',
    DietaryPreference.jain => 'Jain',
  };

  String get code => switch (this) {
    DietaryPreference.veg => 'veg',
    DietaryPreference.nonVeg => 'non_veg',
    DietaryPreference.egg => 'egg',
    DietaryPreference.jain => 'jain',
  };

  static DietaryPreference fromCode(String code) => switch (code) {
    'non_veg' || 'nonVeg' => DietaryPreference.nonVeg,
    'egg' => DietaryPreference.egg,
    'jain' => DietaryPreference.jain,
    _ => DietaryPreference.veg,
  };
}

enum FitnessGoal {
  none,
  muscleGain,
  weightLoss;

  String get label => switch (this) {
    FitnessGoal.none => 'No specific goal',
    FitnessGoal.muscleGain => 'Muscle gain',
    FitnessGoal.weightLoss => 'Weight loss / lean',
  };

  bool get prefersProtein => this != FitnessGoal.none;

  String get code => switch (this) {
    FitnessGoal.none => 'none',
    FitnessGoal.muscleGain => 'muscle_gain',
    FitnessGoal.weightLoss => 'weight_loss',
  };

  static FitnessGoal fromCode(String code) => switch (code) {
    'muscle_gain' || 'muscleGain' => FitnessGoal.muscleGain,
    'weight_loss' || 'weightLoss' => FitnessGoal.weightLoss,
    _ => FitnessGoal.none,
  };
}

class HostelAddress {
  const HostelAddress({
    required this.id,
    required this.label,
    required this.line1,
    required this.hostelName,
    required this.campus,
    required this.latitude,
    required this.longitude,
    this.landmark,
  });

  final String id;
  final String label;
  final String line1;
  final String hostelName;
  final String campus;
  final double latitude;
  final double longitude;
  final String? landmark;

  HostelAddress copyWith({
    String? id,
    String? label,
    String? line1,
    String? hostelName,
    String? campus,
    double? latitude,
    double? longitude,
    String? landmark,
  }) => HostelAddress(
    id: id ?? this.id,
    label: label ?? this.label,
    line1: line1 ?? this.line1,
    hostelName: hostelName ?? this.hostelName,
    campus: campus ?? this.campus,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    landmark: landmark ?? this.landmark,
  );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    required this.selectedAddressId,
    required this.dietaryPreference,
    required this.fitnessGoal,
    this.allergies = const [],
    this.managedKitchenId = 'k_macrobox',
  });

  final String id;
  final String phone;
  final String name;
  final UserRole role;
  final String selectedAddressId;
  final DietaryPreference dietaryPreference;
  final FitnessGoal fitnessGoal;
  final List<String> allergies;
  final String managedKitchenId;

  UserProfile copyWith({
    String? name,
    UserRole? role,
    String? selectedAddressId,
    DietaryPreference? dietaryPreference,
    FitnessGoal? fitnessGoal,
    List<String>? allergies,
    String? managedKitchenId,
  }) => UserProfile(
    id: id,
    phone: phone,
    name: name ?? this.name,
    role: role ?? this.role,
    selectedAddressId: selectedAddressId ?? this.selectedAddressId,
    dietaryPreference: dietaryPreference ?? this.dietaryPreference,
    fitnessGoal: fitnessGoal ?? this.fitnessGoal,
    allergies: allergies ?? this.allergies,
    managedKitchenId: managedKitchenId ?? this.managedKitchenId,
  );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/persistence/seed_data.dart';
import '../domain/models/user_profile.dart';

class AuthController extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    // Ensure kitchen-portal nutrition edits survive app restarts.
    await ref.read(kitchenPortalRepositoryProvider).loadNutritionOverrides();
    final res = await ref.read(authRepositoryProvider).loadProfile();
    return res.dataOrNull;
  }

  Future<void> completeOnboarding({
    required String phone,
    required String name,
    required UserRole role,
    required String addressId,
    required DietaryPreference dietaryPreference,
    required FitnessGoal fitnessGoal,
    List<String> allergies = const [],
    String managedKitchenId = 'k_macrobox',
  }) async {
    final profile = UserProfile(
      id: role == UserRole.student ? SeedData.demoUserId : 'kitchen_demo_1',
      phone: phone,
      name: name.trim().isEmpty
          ? (role == UserRole.student ? 'Aarav Mehta' : 'MacroBox Partner')
          : name.trim(),
      role: role,
      selectedAddressId: addressId,
      dietaryPreference: dietaryPreference,
      fitnessGoal: fitnessGoal,
      allergies: allergies,
      managedKitchenId: managedKitchenId,
    );
    await ref.read(authRepositoryProvider).saveProfile(profile);
    state = AsyncData(profile);
  }

  Future<void> updateProfile(UserProfile profile) async {
    await ref.read(authRepositoryProvider).saveProfile(profile);
    state = AsyncData(profile);
  }

  Future<void> switchRole(UserRole role) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = current.copyWith(role: role);
    await ref.read(authRepositoryProvider).saveProfile(next);
    state = AsyncData(next);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).clearSession();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserProfile?>(AuthController.new);

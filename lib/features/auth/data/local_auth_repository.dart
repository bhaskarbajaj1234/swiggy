import 'package:sqflite/sqflite.dart';

import '../../../../core/errors/result.dart';
import '../../../../core/persistence/app_database.dart';
import '../domain/models/user_profile.dart';
import '../domain/repositories/auth_repository.dart';

class LocalAuthRepository implements AuthRepository {
  const LocalAuthRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Result<UserProfile?>> loadProfile() async {
    try {
      final rows = await _database.db.query('user_profile', limit: 1);
      if (rows.isEmpty) return const Success(null);
      final r = rows.first;
      final allergiesRaw = (r['allergies_csv'] as String?) ?? '';
      return Success(
        UserProfile(
          id: r['id'] as String,
          phone: r['phone'] as String,
          name: r['name'] as String,
          role: r['role'] == 'kitchen' ? UserRole.kitchen : UserRole.student,
          selectedAddressId: r['selected_address_id'] as String,
          dietaryPreference: DietaryPreference.fromCode(
            r['dietary_preference'] as String,
          ),
          fitnessGoal: FitnessGoal.fromCode(r['fitness_goal'] as String),
          allergies: allergiesRaw.isEmpty
              ? const []
              : allergiesRaw.split(',').where((e) => e.isNotEmpty).toList(),
          managedKitchenId: r['managed_kitchen_id'] as String,
        ),
      );
    } catch (e) {
      return Err(StorageFailure(message: 'Failed to load profile.', cause: e));
    }
  }

  @override
  Future<Result<UserProfile>> saveProfile(UserProfile profile) async {
    try {
      await _database.db.insert('user_profile', {
        'id': profile.id,
        'phone': profile.phone,
        'name': profile.name,
        'role': profile.role.name,
        'selected_address_id': profile.selectedAddressId,
        'dietary_preference': profile.dietaryPreference.code,
        'fitness_goal': profile.fitnessGoal.code,
        'allergies_csv': profile.allergies.join(','),
        'managed_kitchen_id': profile.managedKitchenId,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return Success(profile);
    } catch (e) {
      return Err(StorageFailure(message: 'Failed to save profile.', cause: e));
    }
  }

  @override
  Future<Result<void>> clearSession() async {
    try {
      await _database.db.delete('user_profile');
      return const Success(null);
    } catch (e) {
      return Err(StorageFailure(message: 'Failed to sign out.', cause: e));
    }
  }
}

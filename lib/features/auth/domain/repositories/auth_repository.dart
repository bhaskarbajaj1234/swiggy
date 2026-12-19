import '../../../../core/errors/result.dart';
import '../models/user_profile.dart';

abstract interface class AuthRepository {
  Future<Result<UserProfile?>> loadProfile();
  Future<Result<UserProfile>> saveProfile(UserProfile profile);
  Future<Result<void>> clearSession();
}

import '../../../../core/errors/result.dart';
import '../models/meal_pass.dart';

abstract interface class PassRepository {
  Future<Result<MealPass?>> getActivePass(String userId);
  Future<Result<MealPass>> savePass(MealPass pass);
  Future<Result<List<PassTransaction>>> getTransactions(String passId);
  Future<Result<void>> addTransaction(PassTransaction transaction);
}

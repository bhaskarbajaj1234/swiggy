import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/plans.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/persistence/seed_data.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/models/meal_pass.dart';

class PassState {
  const PassState({this.pass, this.transactions = const []});

  final MealPass? pass;
  final List<PassTransaction> transactions;
}

class PassController extends AsyncNotifier<PassState> {
  String get _userId =>
      ref.read(authControllerProvider).valueOrNull?.id ?? SeedData.demoUserId;

  @override
  Future<PassState> build() async {
    final userId =
        ref.watch(authControllerProvider).valueOrNull?.id ??
        SeedData.demoUserId;
    final repo = ref.read(passRepositoryProvider);
    final passRes = await repo.getActivePass(userId);
    final pass = passRes.dataOrNull;
    if (pass == null) {
      return const PassState();
    }
    final txRes = await repo.getTransactions(pass.id);
    return PassState(pass: pass, transactions: txRes.dataOrNull ?? const []);
  }

  Future<Result<MealPass>> purchasePlan(PassPlan plan) async {
    final service = ref.read(passRedemptionServiceProvider);
    final res = await service.purchasePlan(userId: _userId, plan: plan);
    if (res.isSuccess) {
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<MealPass>> buyProteinBoost() async {
    final service = ref.read(passRedemptionServiceProvider);
    final res = await service.buyProteinBoost(userId: _userId);
    if (res.isSuccess) {
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<MealPass>> pauseForDays(int days) async {
    final service = ref.read(passRedemptionServiceProvider);
    final res = await service.pausePass(
      userId: _userId,
      pauseUntil: DateTime.now().add(Duration(days: days)),
    );
    if (res.isSuccess) {
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<Result<MealPass>> resume() async {
    final service = ref.read(passRedemptionServiceProvider);
    final res = await service.resumePass(userId: _userId);
    if (res.isSuccess) {
      ref.invalidateSelf();
      await future;
    }
    return res;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final passControllerProvider = AsyncNotifierProvider<PassController, PassState>(
  PassController.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/persistence/seed_data.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../kitchens/presentation/kitchens_controller.dart';
import '../../meal_pass/presentation/pass_controller.dart';
import '../domain/models/order.dart';

/// Holds the currently selected single-meal pass redemption cart.
final selectedCartItemProvider = StateProvider<MenuItem?>((ref) => null);

final userOrdersProvider = FutureProvider<List<MealOrder>>((ref) async {
  final userId =
      ref.watch(authControllerProvider).valueOrNull?.id ?? SeedData.demoUserId;
  final res = await ref.read(orderRepositoryProvider).getUserOrders(userId);
  return res.fold(
    onSuccess: (orders) => orders,
    onFailure: (f) => throw Exception(f.message),
  );
});

final monthlyProteinProvider = FutureProvider<double>((ref) async {
  final userId =
      ref.watch(authControllerProvider).valueOrNull?.id ?? SeedData.demoUserId;
  // Depend on orders so placing a new meal refreshes the monthly total.
  ref.watch(userOrdersProvider);
  final res = await ref
      .read(orderRepositoryProvider)
      .getMonthlyProteinGrams(userId, DateTime.now());
  return res.dataOrNull ?? 0;
});

class CheckoutController extends StateNotifier<AsyncValue<MealOrder?>> {
  CheckoutController(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  Future<Result<MealOrder>> confirmOrder(MenuItem item) async {
    state = const AsyncLoading();
    final user = _ref.read(authControllerProvider).valueOrNull;
    final addresses = _ref.read(addressesProvider).valueOrNull ?? const [];
    final addressId = user?.selectedAddressId ?? 'addr_hostel_b';
    final addressLabel =
        addresses.where((a) => a.id == addressId).firstOrNull?.label ??
        'Hostel Block B';

    final res = await _ref
        .read(orderRepositoryProvider)
        .placeOrderWithPass(
          userId: user?.id ?? SeedData.demoUserId,
          addressId: addressId,
          addressLabel: addressLabel,
          item: item,
        );

    if (res.isSuccess) {
      final order = res.dataOrNull!;
      state = AsyncData(order);
      _ref.read(selectedCartItemProvider.notifier).state = null;
      await _ref.read(passControllerProvider.notifier).refresh();
      _ref.invalidate(userOrdersProvider);
      _ref.invalidate(monthlyProteinProvider);
    } else {
      state = AsyncError(res.failureOrNull!.message, StackTrace.current);
    }
    return res;
  }
}

final checkoutControllerProvider =
    StateNotifierProvider<CheckoutController, AsyncValue<MealOrder?>>(
      (ref) => CheckoutController(ref),
    );

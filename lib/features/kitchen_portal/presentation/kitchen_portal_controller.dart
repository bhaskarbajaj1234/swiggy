import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/result.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../kitchens/domain/models/nutrition_info.dart';
import '../../orders/domain/models/order.dart';
import '../domain/models/demand_forecast.dart';
import '../domain/models/earnings_summary.dart';

final managedKitchenIdProvider = Provider<String>((ref) {
  return ref.watch(authControllerProvider).valueOrNull?.managedKitchenId ??
      'k_macrobox';
});

final managedKitchenNameProvider = Provider<String>((ref) {
  final id = ref.watch(managedKitchenIdProvider);
  return switch (id) {
    'k_protein_republic' => 'Protein Republic',
    'k_clean_fuel' => 'Clean Fuel Co.',
    'k_tandoor_tiffin' => 'Tandoor & Tiffin Co.',
    'k_millet_bowl' => 'Millet & Bowl Lab',
    'k_gharana' => 'Gharana Home Meals',
    'k_south_spice' => 'South Spice Route',
    'k_curry_craft' => 'Curry Craft Express',
    _ => 'MacroBox Kitchen',
  };
});

final kitchenIncomingOrdersProvider = FutureProvider<List<MealOrder>>((
  ref,
) async {
  final kitchenId = ref.watch(managedKitchenIdProvider);
  final res = await ref
      .read(orderRepositoryProvider)
      .getKitchenOrders(kitchenId);
  return res.fold(
    onSuccess: (orders) => orders,
    onFailure: (f) => throw Exception(f.message),
  );
});

final kitchenMenuManagedProvider = FutureProvider<List<MenuItem>>((ref) async {
  final kitchenId = ref.watch(managedKitchenIdProvider);
  final kitchenName = ref.watch(managedKitchenNameProvider);
  final res = await ref
      .read(kitchenRepositoryProvider)
      .getKitchenMenu(kitchenId: kitchenId, kitchenName: kitchenName);
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (f) => throw Exception(f.message),
  );
});

final forecastContextProvider = StateProvider<ForecastContext>(
  (ref) => const ForecastContext(),
);

final kitchenForecastBundlesProvider =
    FutureProvider<
      ({TierForecastBundle standard, TierForecastBundle highProtein})
    >((ref) async {
      final kitchenId = ref.watch(managedKitchenIdProvider);
      final kitchenName = ref.watch(managedKitchenNameProvider);
      final baseContext = ref.watch(forecastContextProvider);
      final portalRepo = ref.read(kitchenPortalRepositoryProvider);
      final forecaster = ref.read(demandForecastServiceProvider);

      final historyRes = await portalRepo.getDemandHistory(kitchenId);
      final history = historyRes.dataOrNull ?? const [];

      final menuRes = await ref
          .read(kitchenRepositoryProvider)
          .getKitchenMenu(kitchenId: kitchenId, kitchenName: kitchenName);
      final menu = menuRes.dataOrNull ?? const [];
      final itemNames = {for (final m in menu) m.id: m.name};

      final stdScheduled =
          (await portalRepo.countScheduledOrdersForTomorrow(
            kitchenId: kitchenId,
            tier: MealTier.standard,
          )).dataOrNull ??
          0;
      final hpScheduled =
          (await portalRepo.countScheduledOrdersForTomorrow(
            kitchenId: kitchenId,
            tier: MealTier.highProtein,
          )).dataOrNull ??
          0;

      final stdBundle = forecaster.forecastForTier(
        tier: MealTier.standard,
        history: history,
        itemNames: itemNames,
        context: baseContext.copyWith(scheduledOrdersForDay: stdScheduled),
      );
      final hpBundle = forecaster.forecastForTier(
        tier: MealTier.highProtein,
        history: history,
        itemNames: itemNames,
        context: baseContext.copyWith(scheduledOrdersForDay: hpScheduled),
      );

      return (standard: stdBundle, highProtein: hpBundle);
    });

final kitchenEarningsProvider = FutureProvider<EarningsSummary>((ref) async {
  final kitchenId = ref.watch(managedKitchenIdProvider);
  final portalRepo = ref.read(kitchenPortalRepositoryProvider);
  final historyRes = await portalRepo.getDemandHistory(kitchenId);
  final summaryRes = await portalRepo.getEarningsSummary(
    kitchenId: kitchenId,
    history: historyRes.dataOrNull ?? const [],
  );
  return summaryRes.fold(
    onSuccess: (s) => s,
    onFailure: (f) => throw Exception(f.message),
  );
});

class KitchenPortalActions {
  const KitchenPortalActions(this._ref);
  final Ref _ref;

  Future<Result<void>> updateMenuItem({
    required MenuItem item,
    required int priceInr,
    required int dailyCap,
    required NutritionInfo nutrition,
  }) async {
    final res = await _ref
        .read(kitchenPortalRepositoryProvider)
        .saveMenuItemOverride(
          itemId: item.id,
          kitchenId: item.kitchenId,
          itemName: item.name,
          priceInr: priceInr,
          dailyCap: dailyCap,
          nutrition: nutrition,
        );
    if (res.isSuccess) {
      _ref.invalidate(kitchenMenuManagedProvider);
      _ref.invalidate(kitchenForecastBundlesProvider);
    }
    return res;
  }

  Future<void> advanceOrder(MealOrder order, OrderStatus next) async {
    await _ref
        .read(orderRepositoryProvider)
        .updateKitchenOrderStatus(order, next);
    _ref.invalidate(kitchenIncomingOrdersProvider);
  }
}

final kitchenPortalActionsProvider = Provider<KitchenPortalActions>(
  (ref) => KitchenPortalActions(ref),
);

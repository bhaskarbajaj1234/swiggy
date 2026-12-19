import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/meal_tiers.dart';
import '../../../core/di/providers.dart';
import '../../auth/domain/models/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/models/kitchen.dart';

enum TierFilter { all, standard, highProtein }

class KitchenFilters {
  const KitchenFilters({
    this.query = '',
    this.vegOnly = false,
    this.tierFilter = TierFilter.all,
  });

  final String query;
  final bool vegOnly;
  final TierFilter tierFilter;

  KitchenFilters copyWith({
    String? query,
    bool? vegOnly,
    TierFilter? tierFilter,
  }) => KitchenFilters(
    query: query ?? this.query,
    vegOnly: vegOnly ?? this.vegOnly,
    tierFilter: tierFilter ?? this.tierFilter,
  );
}

class KitchenFiltersNotifier extends StateNotifier<KitchenFilters> {
  KitchenFiltersNotifier() : super(const KitchenFilters());

  void setQuery(String query) => state = state.copyWith(query: query);
  void setVegOnly(bool vegOnly) => state = state.copyWith(vegOnly: vegOnly);
  void setTierFilter(TierFilter filter) =>
      state = state.copyWith(tierFilter: filter);
}

final kitchenFiltersProvider =
    StateNotifierProvider<KitchenFiltersNotifier, KitchenFilters>(
      (ref) => KitchenFiltersNotifier(),
    );

final addressesProvider = FutureProvider<List<HostelAddress>>((ref) async {
  final res = await ref.read(kitchenRepositoryProvider).listAddresses();
  return res.fold(
    onSuccess: (list) => list,
    onFailure: (f) => throw Exception(f.message),
  );
});

final kitchensProvider = FutureProvider<List<Kitchen>>((ref) async {
  final filters = ref.watch(kitchenFiltersProvider);
  final user = ref.watch(authControllerProvider).valueOrNull;
  final addressId = user?.selectedAddressId ?? 'addr_hostel_b';

  final res = await ref
      .read(kitchenRepositoryProvider)
      .discoverKitchens(
        addressId: addressId,
        query: filters.query,
        vegOnly: filters.vegOnly,
      );

  return res.fold(
    onSuccess: (list) {
      if (filters.tierFilter == TierFilter.highProtein) {
        return list.where((k) => k.hasHighProtein).toList();
      }
      return list;
    },
    onFailure: (f) => throw Exception(f.message),
  );
});

final kitchenMenuProvider =
    FutureProvider.family<List<MenuItem>, ({String id, String name})>((
      ref,
      arg,
    ) async {
      final res = await ref
          .read(kitchenRepositoryProvider)
          .getKitchenMenu(kitchenId: arg.id, kitchenName: arg.name);
      return res.fold(
        onSuccess: (items) => items,
        onFailure: (f) => throw Exception(f.message),
      );
    });

/// Helper provider for suggesting a Standard fallback meal when a user lacks
/// the 1.5 credits required for a High-Protein meal.
final standardFallbackMealProvider = FutureProvider<MenuItem?>((ref) async {
  final user = ref.watch(authControllerProvider).valueOrNull;
  final res = await ref
      .read(kitchenRepositoryProvider)
      .searchMenuItems(
        addressId: user?.selectedAddressId ?? 'addr_hostel_b',
        query: '',
      );
  final items = res.dataOrNull ?? const [];
  return items.where((m) => m.tier == MealTier.standard).firstOrNull;
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/kitchen_card.dart';
import '../../../core/widgets/mcp_debug_sheet.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../meal_pass/presentation/pass_controller.dart';
import 'kitchens_controller.dart';

class KitchensScreen extends ConsumerStatefulWidget {
  const KitchensScreen({super.key});

  @override
  ConsumerState<KitchensScreen> createState() => _KitchensScreenState();
}

class _KitchensScreenState extends ConsumerState<KitchensScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final addresses = ref.watch(addressesProvider).valueOrNull ?? const [];
    final activeAddress = addresses
        .where((a) => a.id == (user?.selectedAddressId ?? 'addr_hostel_b'))
        .firstOrNull;
    final filters = ref.watch(kitchenFiltersProvider);
    final filterNotifier = ref.read(kitchenFiltersProvider.notifier);
    final kitchensAsync = ref.watch(kitchensProvider);
    final passState = ref.watch(passControllerProvider).valueOrNull;
    final pass = passState?.pass;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    activeAddress?.label ?? 'Hostel Block B',
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              activeAddress?.campus ?? 'HSR Tech Campus',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.screenPadding),
            child: McpDebugPill(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xs,
              AppSpacing.screenPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pass == null)
                  _PassPromoBanner(onTap: () => context.go('/student/pass'))
                else
                  _PassBalanceStrip(
                    creditsText: Formatters.creditsFromHalfUnits(
                      pass.availableHalfUnits,
                    ),
                    stdCount: pass.standardMealsAffordable,
                    hpCount: pass.highProteinMealsAffordable,
                    onTap: () => context.go('/student/pass'),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search kitchens, dishes, or protein bowls',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: filters.query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              filterNotifier.setQuery('');
                            },
                          )
                        : null,
                  ),
                  onChanged: filterNotifier.setQuery,
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: filters.tierFilter == TierFilter.all,
                        onSelected: (_) =>
                            filterNotifier.setTierFilter(TierFilter.all),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Standard · 1 cr'),
                        selected: filters.tierFilter == TierFilter.standard,
                        onSelected: (_) =>
                            filterNotifier.setTierFilter(TierFilter.standard),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        avatar: Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: filters.tierFilter == TierFilter.highProtein
                              ? proteinAccent
                              : null,
                        ),
                        label: const Text('High-Protein Low-Carb · 1.5 cr'),
                        selected: filters.tierFilter == TierFilter.highProtein,
                        selectedColor: isDark
                            ? AppColors.proteinSoftDark
                            : AppColors.proteinSoftLight,
                        labelStyle: TextStyle(
                          color: filters.tierFilter == TierFilter.highProtein
                              ? proteinAccent
                              : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => filterNotifier.setTierFilter(
                          TierFilter.highProtein,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Pure Veg'),
                        selected: filters.vegOnly,
                        onSelected: filterNotifier.setVegOnly,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (user?.fitnessGoal.prefersProtein == true &&
                    filters.tierFilter != TierFilter.highProtein)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      onTap: () =>
                          filterNotifier.setTierFilter(TierFilter.highProtein),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: proteinAccent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Based on your ${user!.fitnessGoal.label.toLowerCase()} goal: '
                              'tap to see verified 30g+ protein meals.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: proteinAccent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: kitchensAsync.when(
              loading: () => const SkeletonList(itemCount: 4, itemHeight: 136),
              error: (err, _) => ErrorState(
                message: err.toString().replaceFirst('Exception: ', ''),
                onRetry: () => ref.invalidate(kitchensProvider),
              ),
              data: (kitchens) {
                if (kitchens.isEmpty) {
                  return EmptyState(
                    icon: Icons.soup_kitchen_outlined,
                    title: 'No kitchens match',
                    message: 'Try clearing search or switching the meal tier filter.',
                    actionLabel: 'Reset filters',
                    onAction: () {
                      _searchCtrl.clear();
                      filterNotifier.setQuery('');
                      filterNotifier.setVegOnly(false);
                      filterNotifier.setTierFilter(TierFilter.all);
                    },
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(kitchensProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.xs,
                      AppSpacing.screenPadding,
                      96,
                    ),
                    itemCount: kitchens.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final k = kitchens[index];
                      return KitchenCard(
                        kitchen: k,
                        onTap: () =>
                            context.push('/student/kitchen/${k.id}', extra: k),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PassPromoBanner extends StatelessWidget {
  const _PassPromoBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardRadius,
      child: Ink(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF231F1B),
          borderRadius: AppRadius.cardRadius,
        ),
        child: const Row(
          children: [
            Icon(Icons.confirmation_number_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Activate a Meal Pass — Starter 10 meals for ₹2,000',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              'View',
              style: TextStyle(
                color: Color(0xFFFFB270),
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassBalanceStrip extends StatelessWidget {
  const _PassBalanceStrip({
    required this.creditsText,
    required this.stdCount,
    required this.hpCount,
    required this.onTap,
  });

  final String creditsText;
  final int stdCount;
  final int hpCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardRadius,
      child: Ink(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 10,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF231F1B),
          borderRadius: AppRadius.cardRadius,
        ),
        child: Row(
          children: [
            Text(
              '$creditsText credits left',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const Spacer(),
            Text(
              '~$stdCount std · ~$hpCount high-protein',
              style: const TextStyle(
                color: Color(0xFFD6CEC4),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/design_tokens.dart';
import '../../auth/domain/models/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../orders/presentation/cart_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final monthlyProtein = ref.watch(monthlyProteinProvider).valueOrNull ?? 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final proteinAccent = isDark
        ? AppColors.proteinDarkAccent
        : AppColors.protein;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primarySoftLight,
                    child: Text(
                      (user?.name ?? 'S').substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Aarav Mehta',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '+91 ${user?.phone ?? '9876543210'} · '
                          '${user?.dietaryPreference.label ?? 'Veg'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (user != null)
                          Text(
                            'Goal: ${user.fitnessGoal.label}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: proteinAccent),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.proteinSoftDark
                  : AppColors.proteinSoftLight,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: proteinAccent.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.bolt_rounded, color: proteinAccent, size: 32),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Protein via Meal Pass this month',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: proteinAccent),
                      ),
                      Text(
                        '${monthlyProtein.round()} g',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: proteinAccent),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Hostel & delivery addresses'),
                  subtitle: const Text('Managed via Swiggy MCP'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/student/addresses'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  subtitle: const Text('Language, theme, reminders, MCP debug'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/student/settings'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Switch to Cloud Kitchen Portal'),
                  subtitle: const Text(
                    'Demo role switch · forecast & menu editor',
                  ),
                  trailing: const Icon(Icons.swap_horiz_rounded),
                  onTap: () async {
                    await ref
                        .read(authControllerProvider.notifier)
                        .switchRole(UserRole.kitchen);
                    if (context.mounted) context.go('/kitchen');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) context.go('/onboarding');
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/models/user_profile.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/kitchen_portal/presentation/kitchen_dashboard_screen.dart';
import '../../features/kitchen_portal/presentation/kitchen_earnings_screen.dart';
import '../../features/kitchen_portal/presentation/kitchen_forecast_screen.dart';
import '../../features/kitchens/domain/models/kitchen.dart';
import '../../features/kitchens/presentation/kitchen_detail_screen.dart';
import '../../features/kitchens/presentation/kitchens_screen.dart';
import '../../features/meal_pass/presentation/pass_screen.dart';
import '../../features/orders/domain/models/order.dart';
import '../../features/orders/presentation/cart_screen.dart';
import '../../features/orders/presentation/order_tracking_screen.dart';
import '../../features/orders/presentation/orders_history_screen.dart';
import '../../features/profile/presentation/hostel_address_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/settings_screen.dart';
import '../../features/schedule/presentation/schedule_screen.dart';
import '../theme/design_tokens.dart';
import '../widgets/voice_sheet.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/onboarding',
    redirect: (context, state) {
      if (authState.isLoading) return null;
      final user = authState.valueOrNull;
      final loc = state.matchedLocation;
      final isOnboarding = loc == '/onboarding';

      if (user == null) {
        return isOnboarding ? null : '/onboarding';
      }
      if (isOnboarding) {
        return user.role == UserRole.student ? '/student/kitchens' : '/kitchen';
      }
      if (user.role == UserRole.student && loc.startsWith('/kitchen')) {
        return '/student/kitchens';
      }
      if (user.role == UserRole.kitchen && loc.startsWith('/student')) {
        return '/kitchen';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _StudentShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/kitchens',
                builder: (_, _) => const KitchensScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/pass',
                builder: (_, _) => const PassScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/schedule',
                builder: (_, _) => const ScheduleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/orders',
                builder: (_, _) => const OrdersHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/student/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/student/kitchen/:id',
        builder: (_, state) => KitchenDetailScreen(
          kitchenId: state.pathParameters['id']!,
          kitchen: state.extra as Kitchen?,
        ),
      ),
      GoRoute(path: '/student/cart', builder: (_, _) => const CartScreen()),
      GoRoute(
        path: '/student/tracking/:id',
        builder: (_, state) => OrderTrackingScreen(
          orderId: state.pathParameters['id']!,
          initialOrder: state.extra as MealOrder?,
        ),
      ),
      GoRoute(
        path: '/student/settings',
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/student/addresses',
        builder: (_, _) => const HostelAddressScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _KitchenShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/kitchen',
                builder: (_, _) => const KitchenDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/kitchen/forecast',
                builder: (_, _) => const KitchenForecastScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/kitchen/earnings',
                builder: (_, _) => const KitchenEarningsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _StudentShell extends StatelessWidget {
  const _StudentShell({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'hey_stay_fab',
        onPressed: () => VoiceSheet.show(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.mic_rounded),
        label: const Text(
          'Hey Stay',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Kitchens',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'Pass',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _KitchenShell extends StatelessWidget {
  const _KitchenShell({required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.soup_kitchen_outlined),
            selectedIcon: Icon(Icons.soup_kitchen_rounded),
            label: 'Orders & Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Forecast',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Earnings',
          ),
        ],
      ),
    );
  }
}

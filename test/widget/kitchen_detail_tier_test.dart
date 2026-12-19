import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swiggy_stay/core/di/providers.dart';
import 'package:swiggy_stay/core/mcp/mcp_call_log.dart';
import 'package:swiggy_stay/core/mcp/mock_swiggy_mcp_client.dart';
import 'package:swiggy_stay/core/theme/app_theme.dart';
import 'package:swiggy_stay/features/kitchens/data/mcp_kitchen_mapper.dart';
import 'package:swiggy_stay/features/kitchens/data/mcp_kitchen_repository.dart';
import 'package:swiggy_stay/features/kitchens/data/nutrition_catalog.dart';
import 'package:swiggy_stay/features/kitchens/domain/models/kitchen.dart';
import 'package:swiggy_stay/features/kitchens/presentation/kitchen_detail_screen.dart';

void main() {
  testWidgets(
    'KitchenDetailScreen filters Standard vs High-Protein with macro chips',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final mockClient = MockSwiggyMcpClient(
        callLog: McpCallLogNotifier(),
        simulatedDelay: Duration.zero,
      );
      final repo = McpKitchenRepository(
        mcpClient: mockClient,
        mapper: McpKitchenMapper(nutritionCatalog: NutritionCatalog()),
      );

      const kitchen = Kitchen(
        id: 'k_macrobox',
        name: 'MacroBox Kitchen',
        area: 'HSR Sector 2',
        cuisines: ['High-Protein Bowls'],
        rating: 4.6,
        etaMinutes: 22,
        fixedMealPriceInr: 150,
        isVegOnly: false,
        isOpen: true,
        distanceKm: 1.1,
        highProteinCount: 3,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            swiggyMcpClientProvider.overrideWithValue(mockClient),
            kitchenRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const KitchenDetailScreen(
              kitchenId: 'k_macrobox',
              kitchen: kitchen,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Herb Grilled Chicken Bowl'), findsOneWidget);
      expect(find.text('42g protein'), findsOneWidget);
      expect(find.text('1.5 credits'), findsWidgets);

      await tester.tap(find.text('High-Protein · 1.5 cr'));
      await tester.pumpAndSettle();

      expect(find.text('Herb Grilled Chicken Bowl'), findsOneWidget);
      expect(find.text('Homestyle Dal Khichdi Bowl'), findsNothing);
    },
  );
}

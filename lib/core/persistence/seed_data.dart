import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../config/meal_tiers.dart';
import '../mcp/mock_swiggy_mcp_client.dart';
import '../utils/formatters.dart';
import '../../features/kitchens/data/nutrition_catalog.dart';

/// Seeds deterministic realistic data on first launch:
/// - Default demo student profile (no forced signup barrier for demo recording)
/// - Past orders this month so the monthly protein counter has real numbers
/// - 2 upcoming scheduled meals so the planner looks alive immediately
/// - 90 days of per-item, per-tier demand history across all 8 kitchens
class SeedData {
  const SeedData._();

  static const String demoUserId = 'student_demo_1';

  static Future<void> seed(Database db) async {
    final now = DateTime.now();
    final batch = db.batch();

    // Seed sample historical orders from this month so Profile shows protein stats
    // and Orders history isn't empty even before the demo user places an order.
    final sampleOrders = [
      (
        id: 'STAY-4981',
        daysAgo: 2,
        kitchenId: 'k_macrobox',
        kitchenName: 'MacroBox Kitchen',
        itemId: 'm_mb_1',
        itemName: 'Herb Grilled Chicken Bowl',
        tier: MealTier.highProtein,
        price: 220,
        protein: 42.0,
        carbs: 18.0,
        calories: 348,
        rating: 5,
      ),
      (
        id: 'STAY-4974',
        daysAgo: 4,
        kitchenId: 'k_tandoor_tiffin',
        kitchenName: 'Tandoor & Tiffin Co.',
        itemId: 'm_tt_3',
        itemName: 'Dal Makhani & Lachha Thali',
        tier: MealTier.standard,
        price: 145,
        protein: 16.0,
        carbs: 66.0,
        calories: 481,
        rating: 4,
      ),
      (
        id: 'STAY-4962',
        daysAgo: 6,
        kitchenId: 'k_protein_republic',
        kitchenName: 'Protein Republic',
        itemId: 'm_pr_1',
        itemName: 'Tandoori Chicken Breast Salad',
        tier: MealTier.highProtein,
        price: 220,
        protein: 44.0,
        carbs: 16.0,
        calories: 330,
        rating: 5,
      ),
      (
        id: 'STAY-4950',
        daysAgo: 9,
        kitchenId: 'k_millet_bowl',
        kitchenName: 'Millet & Bowl Lab',
        itemId: 'm_ml_4',
        itemName: 'Foxtail Millet Bisi Bele Bath',
        tier: MealTier.standard,
        price: 145,
        protein: 14.0,
        carbs: 55.0,
        calories: 375,
        rating: 5,
      ),
    ];

    for (final o in sampleOrders) {
      batch.insert('orders', {
        'id': o.id,
        'user_id': demoUserId,
        'kitchen_id': o.kitchenId,
        'kitchen_name': o.kitchenName,
        'item_id': o.itemId,
        'item_name': o.itemName,
        'tier': o.tier.id,
        'credit_half_units': MealTierRules.configFor(o.tier).creditHalfUnits,
        'menu_price_inr': o.price,
        'protein_grams': o.protein,
        'carbs_grams': o.carbs,
        'calories': o.calories,
        'status': 'delivered',
        'placed_at': now.subtract(Duration(days: o.daysAgo)).toIso8601String(),
        'eta_minutes': 0,
        'delivery_partner_name': 'Suresh M.',
        'address_label': 'Hostel Block B',
        'payment_method': 'Paid via Meal Pass',
        'rating': o.rating,
        'feedback': null,
        'is_scheduled': 0,
      });
    }

    // Seed 90 days of deterministic demand history per kitchen, item, and tier.
    // Standard meals dip ~18% on Fri–Sun; High-Protein surges on Mon–Thu gym days.
    final catalog = NutritionCatalog();
    final rng = Random(20261219);
    for (var d = 90; d >= 1; d--) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: d));
      final dateKey = Formatters.dateKey(date);
      final weekday = date.weekday; // 1 = Mon .. 7 = Sun
      final trendBoost = (90 - d) / 90.0 * 0.12; // mild organic growth

      for (final item in MockSwiggyMcpClient.seededMenuItems) {
        final nutrition = catalog.lookup(item.id);
        final tier = nutrition?.effectiveTier ?? MealTier.standard;

        final baseUnits = switch (tier) {
          MealTier.standard => 18 + rng.nextInt(7),
          MealTier.highProtein => 11 + rng.nextInt(6),
        };

        final seasonFactor = switch (tier) {
          MealTier.standard => switch (weekday) {
            DateTime.friday => 0.82,
            DateTime.saturday => 0.76,
            DateTime.sunday => 0.79,
            DateTime.wednesday => 1.08,
            _ => 1.02,
          },
          MealTier.highProtein => switch (weekday) {
            DateTime.monday => 1.24,
            DateTime.tuesday => 1.18,
            DateTime.wednesday => 1.20,
            DateTime.thursday => 1.12,
            DateTime.friday => 0.90,
            DateTime.saturday => 0.70,
            DateTime.sunday => 0.72,
            _ => 1.0,
          },
        };

        final noise = (rng.nextDouble() - 0.5) * 0.16;
        final units = max(
          3,
          (baseUnits * seasonFactor * (1 + trendBoost + noise)).round(),
        );

        batch.insert('demand_history', {
          'date_key': dateKey,
          'kitchen_id': item.kitchenId,
          'item_id': item.id,
          'tier': tier.id,
          'units_sold': units,
        });
      }
    }

    await batch.commit(noResult: true);
  }
}

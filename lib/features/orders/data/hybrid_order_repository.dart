import 'package:sqflite/sqflite.dart';

import '../../../../core/config/meal_tiers.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/mcp/mcp_dtos.dart';
import '../../../../core/mcp/swiggy_mcp_client.dart';
import '../../../../core/persistence/app_database.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../../meal_pass/domain/services/pass_redemption_service.dart';
import '../domain/models/order.dart';
import '../domain/repositories/order_repository.dart';
import 'mcp_order_mapper.dart';

/// Orchestrates Swiggy MCP cart/order placement with our local Meal Pass
/// wallet (`PassRedemptionService`) and SQLite persistence.
class HybridOrderRepository implements OrderRepository {
  HybridOrderRepository({
    required this.mcpClient,
    required this.passService,
    required this.database,
  });

  final SwiggyMcpClient mcpClient;
  final PassRedemptionService passService;
  final AppDatabase database;

  @override
  Future<Result<MealOrder>> placeOrderWithPass({
    required String userId,
    required String addressId,
    required String addressLabel,
    required MenuItem item,
    bool isScheduled = false,
    bool consumeReservation = false,
  }) async {
    // 1. Validate pass balance before invoking MCP order placement.
    final passRes = await passService.repository.getActivePass(userId);
    final pass = passRes.dataOrNull;
    if (pass == null) {
      return const Err(
        NotFoundFailure(message: 'Activate a Meal Pass before ordering.'),
      );
    }
    final cost = MealTierRules.configFor(item.tier).creditHalfUnits;
    final pool = consumeReservation
        ? pass.remainingHalfUnits
        : pass.availableHalfUnits;
    if (pass.isPaused) {
      return const Err(
        ValidationFailure(
          message: 'Your pass is paused. Resume it to place an order.',
        ),
      );
    }
    if (pool < cost) {
      return Err(
        InsufficientCreditsFailure(
          message: 'Not enough credits for ${item.name}.',
          requiredHalfUnits: cost,
          availableHalfUnits: pool,
          canAffordStandard: pool >= MealTierRules.standard.creditHalfUnits,
        ),
      );
    }

    // 2. Build cart via Swiggy MCP.
    final cartRes = await mcpClient.createOrUpdateCart(
      addressId: addressId,
      kitchenId: item.kitchenId,
      items: [McpCartLineInput(itemId: item.id, quantity: 1)],
    );
    if (cartRes.isError) return Err(cartRes.failureOrNull!);

    // 3. Place order via Swiggy MCP marked as paid via Meal Pass.
    final orderRes = await mcpClient.placeOrder(
      cartId: cartRes.dataOrNull!.cartId,
      paymentReference: 'MEAL_PASS:${pass.id}',
      deliveryNote: 'Deliver to $addressLabel',
    );
    if (orderRes.isError) return Err(orderRes.failureOrNull!);

    final order = McpOrderMapper.fromMcpPlacement(
      dto: orderRes.dataOrNull!,
      userId: userId,
      item: item,
      addressLabel: addressLabel,
      isScheduled: isScheduled,
    );

    // 4. Deduct Meal Pass credits in our wallet service.
    final deductRes = await passService.redeemMeal(
      userId: userId,
      tier: item.tier,
      itemName: item.name,
      orderReferenceId: order.id,
      consumeReservation: consumeReservation,
    );
    if (deductRes.isError) return Err(deductRes.failureOrNull!);

    // 5. Persist locally for order history, kitchen incoming feed & protein stats.
    await _insertOrder(order);
    return Success(order);
  }

  @override
  Future<Result<MealOrder>> refreshOrderStatus(MealOrder order) async {
    if (order.status == OrderStatus.delivered ||
        order.status == OrderStatus.cancelled) {
      return Success(order);
    }
    final statusRes = await mcpClient.getOrderStatus(orderId: order.id);
    if (statusRes.isError) return Err(statusRes.failureOrNull!);
    final updated = McpOrderMapper.applyStatusUpdate(
      order,
      statusRes.dataOrNull!,
    );
    await _insertOrder(updated);
    return Success(updated);
  }

  @override
  Future<Result<List<MealOrder>>> getUserOrders(String userId) async {
    try {
      final rows = await database.db.query(
        'orders',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'placed_at DESC',
      );
      return Success(rows.map(_fromRow).toList());
    } catch (e) {
      return Err(StorageFailure(message: 'Failed to load orders.', cause: e));
    }
  }

  @override
  Future<Result<List<MealOrder>>> getKitchenOrders(String kitchenId) async {
    try {
      final rows = await database.db.query(
        'orders',
        where: 'kitchen_id = ?',
        whereArgs: [kitchenId],
        orderBy: 'placed_at DESC',
      );
      return Success(rows.map(_fromRow).toList());
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to load kitchen orders.', cause: e),
      );
    }
  }

  @override
  Future<Result<MealOrder>> updateKitchenOrderStatus(
    MealOrder order,
    OrderStatus status,
  ) async {
    final updated = order.copyWith(status: status);
    await _insertOrder(updated);
    return Success(updated);
  }

  @override
  Future<Result<MealOrder>> submitRating({
    required String orderId,
    required int rating,
    String? feedback,
  }) async {
    try {
      await database.db.update(
        'orders',
        {'rating': rating, 'feedback': feedback},
        where: 'id = ?',
        whereArgs: [orderId],
      );
      final rows = await database.db.query(
        'orders',
        where: 'id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return const Err(NotFoundFailure(message: 'Order not found.'));
      }
      return Success(_fromRow(rows.first));
    } catch (e) {
      return Err(
        StorageFailure(message: 'Failed to save order rating.', cause: e),
      );
    }
  }

  @override
  Future<Result<double>> getMonthlyProteinGrams(
    String userId,
    DateTime month,
  ) async {
    final res = await getUserOrders(userId);
    if (res.isError) return Err(res.failureOrNull!);
    final orders = res.dataOrNull ?? const [];
    final total = orders
        .where(
          (o) =>
              o.status != OrderStatus.cancelled &&
              o.placedAt.year == month.year &&
              o.placedAt.month == month.month,
        )
        .fold<double>(0, (sum, o) => sum + o.proteinGrams);
    return Success(total);
  }

  Future<void> _insertOrder(MealOrder order) async {
    await database.db.insert('orders', {
      'id': order.id,
      'user_id': order.userId,
      'kitchen_id': order.kitchenId,
      'kitchen_name': order.kitchenName,
      'item_id': order.itemId,
      'item_name': order.itemName,
      'tier': order.tier.id,
      'credit_half_units': order.creditHalfUnits,
      'menu_price_inr': order.menuPriceInr,
      'protein_grams': order.proteinGrams,
      'carbs_grams': order.carbsGrams,
      'calories': order.calories,
      'status': order.status.code,
      'placed_at': order.placedAt.toIso8601String(),
      'eta_minutes': order.etaMinutes,
      'delivery_partner_name': order.deliveryPartnerName,
      'address_label': order.addressLabel,
      'payment_method': order.paymentMethod,
      'rating': order.rating,
      'feedback': order.feedback,
      'is_scheduled': order.isScheduled ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  MealOrder _fromRow(Map<String, Object?> r) => MealOrder(
    id: r['id'] as String,
    userId: r['user_id'] as String,
    kitchenId: r['kitchen_id'] as String,
    kitchenName: r['kitchen_name'] as String,
    itemId: r['item_id'] as String,
    itemName: r['item_name'] as String,
    tier: MealTier.fromId(r['tier'] as String),
    creditHalfUnits: r['credit_half_units'] as int,
    menuPriceInr: r['menu_price_inr'] as int,
    proteinGrams: (r['protein_grams'] as num).toDouble(),
    carbsGrams: (r['carbs_grams'] as num).toDouble(),
    calories: r['calories'] as int,
    status: OrderStatus.fromCode(r['status'] as String),
    placedAt: DateTime.parse(r['placed_at'] as String),
    etaMinutes: r['eta_minutes'] as int,
    deliveryPartnerName: r['delivery_partner_name'] as String,
    addressLabel: r['address_label'] as String,
    paymentMethod: r['payment_method'] as String,
    rating: r['rating'] as int?,
    feedback: r['feedback'] as String?,
    isScheduled: (r['is_scheduled'] as int) == 1,
  );
}

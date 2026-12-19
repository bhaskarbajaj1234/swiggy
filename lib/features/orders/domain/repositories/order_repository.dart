import '../../../../core/errors/result.dart';
import '../../../kitchens/domain/models/kitchen.dart';
import '../models/order.dart';

abstract interface class OrderRepository {
  Future<Result<MealOrder>> placeOrderWithPass({
    required String userId,
    required String addressId,
    required String addressLabel,
    required MenuItem item,
    bool isScheduled = false,
    bool consumeReservation = false,
  });

  Future<Result<MealOrder>> refreshOrderStatus(MealOrder order);

  Future<Result<List<MealOrder>>> getUserOrders(String userId);

  Future<Result<List<MealOrder>>> getKitchenOrders(String kitchenId);

  Future<Result<MealOrder>> updateKitchenOrderStatus(
    MealOrder order,
    OrderStatus status,
  );

  Future<Result<MealOrder>> submitRating({
    required String orderId,
    required int rating,
    String? feedback,
  });

  Future<Result<double>> getMonthlyProteinGrams(String userId, DateTime month);
}

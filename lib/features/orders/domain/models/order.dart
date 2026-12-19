import '../../../../core/config/meal_tiers.dart';

enum OrderStatus {
  placed,
  preparing,
  ready,
  outForDelivery,
  delivered,
  cancelled;

  String get label => switch (this) {
    OrderStatus.placed => 'Order placed',
    OrderStatus.preparing => 'Preparing',
    OrderStatus.ready => 'Ready for pickup',
    OrderStatus.outForDelivery => 'Out for delivery',
    OrderStatus.delivered => 'Delivered',
    OrderStatus.cancelled => 'Cancelled',
  };

  String get code => switch (this) {
    OrderStatus.placed => 'placed',
    OrderStatus.preparing => 'preparing',
    OrderStatus.ready => 'ready',
    OrderStatus.outForDelivery => 'out_for_delivery',
    OrderStatus.delivered => 'delivered',
    OrderStatus.cancelled => 'cancelled',
  };

  int get stepIndex => switch (this) {
    OrderStatus.placed => 0,
    OrderStatus.preparing => 1,
    OrderStatus.ready => 1,
    OrderStatus.outForDelivery => 2,
    OrderStatus.delivered => 3,
    OrderStatus.cancelled => -1,
  };

  static OrderStatus fromCode(String code) => switch (code) {
    'preparing' => OrderStatus.preparing,
    'ready' => OrderStatus.ready,
    'out_for_delivery' || 'outForDelivery' => OrderStatus.outForDelivery,
    'delivered' => OrderStatus.delivered,
    'cancelled' => OrderStatus.cancelled,
    _ => OrderStatus.placed,
  };
}

class MealOrder {
  const MealOrder({
    required this.id,
    required this.userId,
    required this.kitchenId,
    required this.kitchenName,
    required this.itemId,
    required this.itemName,
    required this.tier,
    required this.creditHalfUnits,
    required this.menuPriceInr,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.calories,
    required this.status,
    required this.placedAt,
    required this.etaMinutes,
    required this.deliveryPartnerName,
    required this.addressLabel,
    this.paymentMethod = 'Paid via Meal Pass',
    this.rating,
    this.feedback,
    this.isScheduled = false,
  });

  final String id;
  final String userId;
  final String kitchenId;
  final String kitchenName;
  final String itemId;
  final String itemName;
  final MealTier tier;
  final int creditHalfUnits;
  final int menuPriceInr;
  final double proteinGrams;
  final double carbsGrams;
  final int calories;
  final OrderStatus status;
  final DateTime placedAt;
  final int etaMinutes;
  final String deliveryPartnerName;
  final String addressLabel;
  final String paymentMethod;
  final int? rating;
  final String? feedback;
  final bool isScheduled;

  MealOrder copyWith({
    OrderStatus? status,
    int? etaMinutes,
    String? deliveryPartnerName,
    int? rating,
    String? feedback,
  }) => MealOrder(
    id: id,
    userId: userId,
    kitchenId: kitchenId,
    kitchenName: kitchenName,
    itemId: itemId,
    itemName: itemName,
    tier: tier,
    creditHalfUnits: creditHalfUnits,
    menuPriceInr: menuPriceInr,
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
    calories: calories,
    status: status ?? this.status,
    placedAt: placedAt,
    etaMinutes: etaMinutes ?? this.etaMinutes,
    deliveryPartnerName: deliveryPartnerName ?? this.deliveryPartnerName,
    addressLabel: addressLabel,
    paymentMethod: paymentMethod,
    rating: rating ?? this.rating,
    feedback: feedback ?? this.feedback,
    isScheduled: isScheduled,
  );
}

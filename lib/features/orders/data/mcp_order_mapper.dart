import '../../../core/mcp/mcp_dtos.dart';
import '../../kitchens/domain/models/kitchen.dart';
import '../domain/models/order.dart';

class McpOrderMapper {
  const McpOrderMapper._();

  static MealOrder fromMcpPlacement({
    required McpOrderDto dto,
    required String userId,
    required MenuItem item,
    required String addressLabel,
    bool isScheduled = false,
  }) {
    return MealOrder(
      id: dto.orderId,
      userId: userId,
      kitchenId: item.kitchenId,
      kitchenName: item.kitchenName,
      itemId: item.id,
      itemName: item.name,
      tier: item.tier,
      creditHalfUnits: item.creditHalfUnits,
      menuPriceInr: item.priceInr,
      proteinGrams: item.nutrition?.proteinGrams ?? 0,
      carbsGrams: item.nutrition?.carbsGrams ?? 0,
      calories: item.nutrition?.calories ?? 0,
      status: OrderStatus.fromCode(dto.status),
      placedAt: DateTime.tryParse(dto.placedAtIso) ?? DateTime.now(),
      etaMinutes: dto.etaMinutes,
      deliveryPartnerName: dto.deliveryPartnerName,
      addressLabel: addressLabel,
      isScheduled: isScheduled,
    );
  }

  static MealOrder applyStatusUpdate(MealOrder order, McpOrderStatusDto dto) {
    return order.copyWith(
      status: OrderStatus.fromCode(dto.status),
      etaMinutes: dto.etaMinutes,
      deliveryPartnerName: dto.deliveryPartnerName ?? order.deliveryPartnerName,
    );
  }
}

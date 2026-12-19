/// Raw DTOs mirroring the configurable Swiggy MCP JSON-RPC tool contract.
///
/// UI code must NEVER import this file directly; map DTOs into domain models
/// inside `features/*/data/*_mapper.dart`.
///
/// NOTE: Nutrition macros and High-Protein tier tags are intentionally absent
/// from [McpMenuItemDto] because we do not fabricate unconfirmed MCP fields.
/// Those are merged from `NutritionCatalog` in the mapper layer.
class McpAddressDto {
  const McpAddressDto({
    required this.id,
    required this.label,
    required this.line1,
    required this.hostelName,
    required this.campus,
    required this.latitude,
    required this.longitude,
    this.landmark,
  });

  final String id;
  final String label;
  final String line1;
  final String hostelName;
  final String campus;
  final double latitude;
  final double longitude;
  final String? landmark;

  factory McpAddressDto.fromJson(Map<String, dynamic> json) => McpAddressDto(
    id: json['id'] as String,
    label: json['label'] as String? ?? 'Hostel',
    line1: json['line1'] as String? ?? '',
    hostelName: json['hostel_name'] as String? ?? '',
    campus: json['campus'] as String? ?? '',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
    landmark: json['landmark'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'line1': line1,
    'hostel_name': hostelName,
    'campus': campus,
    'latitude': latitude,
    'longitude': longitude,
    if (landmark != null) 'landmark': landmark,
  };
}

class McpKitchenDto {
  const McpKitchenDto({
    required this.id,
    required this.name,
    required this.area,
    required this.cuisines,
    required this.rating,
    required this.etaMinutes,
    required this.fixedMealPriceInr,
    required this.isVegOnly,
    required this.isOpen,
    required this.distanceKm,
  });

  final String id;
  final String name;
  final String area;
  final List<String> cuisines;
  final double rating;
  final int etaMinutes;
  final int fixedMealPriceInr;
  final bool isVegOnly;
  final bool isOpen;
  final double distanceKm;

  factory McpKitchenDto.fromJson(Map<String, dynamic> json) => McpKitchenDto(
    id: json['id'] as String,
    name: json['name'] as String,
    area: json['area'] as String? ?? '',
    cuisines:
        (json['cuisines'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    rating: (json['rating'] as num?)?.toDouble() ?? 4.0,
    etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 25,
    fixedMealPriceInr: (json['fixed_meal_price_inr'] as num?)?.toInt() ?? 150,
    isVegOnly: json['is_veg_only'] as bool? ?? false,
    isOpen: json['is_open'] as bool? ?? true,
    distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 1.2,
  );
}

class McpMenuItemDto {
  const McpMenuItemDto({
    required this.id,
    required this.kitchenId,
    required this.name,
    required this.description,
    required this.priceInr,
    required this.dietaryTag,
    required this.category,
    required this.isAvailable,
    this.availableQty = 40,
  });

  final String id;
  final String kitchenId;
  final String name;
  final String description;
  final int priceInr;

  /// Raw string: `'veg'`, `'non_veg'`, `'egg'`, `'jain'`.
  final String dietaryTag;
  final String category;
  final bool isAvailable;
  final int availableQty;

  factory McpMenuItemDto.fromJson(Map<String, dynamic> json) => McpMenuItemDto(
    id: json['id'] as String,
    kitchenId: json['kitchen_id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    priceInr: (json['price_inr'] as num?)?.toInt() ?? 150,
    dietaryTag: json['dietary_tag'] as String? ?? 'veg',
    category: json['category'] as String? ?? 'Meals',
    isAvailable: json['is_available'] as bool? ?? true,
    availableQty: (json['available_qty'] as num?)?.toInt() ?? 40,
  );
}

class McpCartLineInput {
  const McpCartLineInput({required this.itemId, required this.quantity});

  final String itemId;
  final int quantity;

  Map<String, dynamic> toJson() => {'item_id': itemId, 'quantity': quantity};
}

class McpCartDto {
  const McpCartDto({
    required this.cartId,
    required this.kitchenId,
    required this.addressId,
    required this.subtotalInr,
    required this.deliveryFeeInr,
    required this.taxesInr,
    required this.items,
  });

  final String cartId;
  final String kitchenId;
  final String addressId;
  final int subtotalInr;
  final int deliveryFeeInr;
  final int taxesInr;
  final List<McpCartLineInput> items;

  factory McpCartDto.fromJson(Map<String, dynamic> json) => McpCartDto(
    cartId: json['cart_id'] as String,
    kitchenId: json['kitchen_id'] as String,
    addressId: json['address_id'] as String,
    subtotalInr: (json['subtotal_inr'] as num?)?.toInt() ?? 0,
    deliveryFeeInr: (json['delivery_fee_inr'] as num?)?.toInt() ?? 0,
    taxesInr: (json['taxes_inr'] as num?)?.toInt() ?? 0,
    items: (json['items'] as List<dynamic>? ?? const [])
        .map(
          (e) => McpCartLineInput(
            itemId: (e as Map<String, dynamic>)['item_id'] as String,
            quantity: (e['quantity'] as num?)?.toInt() ?? 1,
          ),
        )
        .toList(),
  );
}

class McpOrderDto {
  const McpOrderDto({
    required this.orderId,
    required this.kitchenId,
    required this.status,
    required this.placedAtIso,
    required this.etaMinutes,
    required this.deliveryPartnerName,
    required this.paymentReference,
  });

  final String orderId;
  final String kitchenId;
  final String status;
  final String placedAtIso;
  final int etaMinutes;
  final String deliveryPartnerName;
  final String paymentReference;

  factory McpOrderDto.fromJson(Map<String, dynamic> json) => McpOrderDto(
    orderId: json['order_id'] as String,
    kitchenId: json['kitchen_id'] as String,
    status: json['status'] as String? ?? 'placed',
    placedAtIso:
        json['placed_at'] as String? ?? DateTime.now().toIso8601String(),
    etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 24,
    deliveryPartnerName:
        json['delivery_partner_name'] as String? ?? 'Assigned soon',
    paymentReference: json['payment_reference'] as String? ?? '',
  );
}

class McpOrderStatusDto {
  const McpOrderStatusDto({
    required this.orderId,
    required this.status,
    required this.etaMinutes,
    required this.updatedAtIso,
    this.deliveryPartnerName,
  });

  final String orderId;
  final String status;
  final int etaMinutes;
  final String updatedAtIso;
  final String? deliveryPartnerName;

  factory McpOrderStatusDto.fromJson(Map<String, dynamic> json) =>
      McpOrderStatusDto(
        orderId: json['order_id'] as String,
        status: json['status'] as String? ?? 'placed',
        etaMinutes: (json['eta_minutes'] as num?)?.toInt() ?? 0,
        updatedAtIso:
            json['updated_at'] as String? ?? DateTime.now().toIso8601String(),
        deliveryPartnerName: json['delivery_partner_name'] as String?,
      );
}

enum McpAddressAction { create, update, list }

class McpCallLogEntry {
  const McpCallLogEntry({
    required this.toolName,
    required this.latencyMs,
    required this.succeeded,
    required this.isMock,
    required this.timestamp,
    this.errorMessage,
  });

  final String toolName;
  final int latencyMs;
  final bool succeeded;
  final bool isMock;
  final DateTime timestamp;
  final String? errorMessage;
}

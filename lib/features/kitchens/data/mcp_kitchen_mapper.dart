import '../../../core/mcp/mcp_dtos.dart';
import '../../auth/domain/models/user_profile.dart';
import '../domain/models/kitchen.dart';
import 'nutrition_catalog.dart';

/// Maps raw Swiggy MCP DTOs into domain models while merging the separate
/// [NutritionCatalog] overlay.
class McpKitchenMapper {
  const McpKitchenMapper({required this.nutritionCatalog});

  final NutritionCatalog nutritionCatalog;

  Kitchen mapKitchen(McpKitchenDto dto, {int highProteinCount = 0}) {
    return Kitchen(
      id: dto.id,
      name: dto.name,
      area: dto.area,
      cuisines: dto.cuisines,
      rating: dto.rating,
      etaMinutes: dto.etaMinutes,
      fixedMealPriceInr: dto.fixedMealPriceInr,
      isVegOnly: dto.isVegOnly,
      isOpen: dto.isOpen,
      distanceKm: dto.distanceKm,
      highProteinCount: highProteinCount,
    );
  }

  MenuItem mapMenuItem(McpMenuItemDto dto, {required String kitchenName}) {
    final nutrition = nutritionCatalog.lookup(dto.id);
    return MenuItem(
      id: dto.id,
      kitchenId: dto.kitchenId,
      kitchenName: kitchenName,
      name: dto.name,
      description: dto.description,
      priceInr: dto.priceInr,
      dietaryTag: DietaryPreference.fromCode(dto.dietaryTag),
      category: dto.category,
      isAvailable: dto.isAvailable,
      availableQty: dto.availableQty,
      nutrition: nutrition,
    );
  }

  HostelAddress mapAddress(McpAddressDto dto) => HostelAddress(
    id: dto.id,
    label: dto.label,
    line1: dto.line1,
    hostelName: dto.hostelName,
    campus: dto.campus,
    latitude: dto.latitude,
    longitude: dto.longitude,
    landmark: dto.landmark,
  );

  McpAddressDto toAddressDto(HostelAddress address) => McpAddressDto(
    id: address.id,
    label: address.label,
    line1: address.line1,
    hostelName: address.hostelName,
    campus: address.campus,
    latitude: address.latitude,
    longitude: address.longitude,
    landmark: address.landmark,
  );
}

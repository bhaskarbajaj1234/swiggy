import '../errors/result.dart';
import 'mcp_dtos.dart';

/// Abstract contract for all Swiggy MCP tool invocations.
///
/// The real tool names are bound via `Env` (`--dart-define`) inside
/// `HttpSwiggyMcpClient` so production MCP schemas can be plugged in without
/// touching repositories, services, or UI.
abstract interface class SwiggyMcpClient {
  bool get isMock;

  Future<Result<List<McpKitchenDto>>> discoverKitchens({
    required String addressId,
    String? query,
    bool vegOnly = false,
  });

  Future<Result<List<McpMenuItemDto>>> getKitchenMenu({
    required String kitchenId,
  });

  Future<Result<List<McpMenuItemDto>>> searchMenuItems({
    required String addressId,
    required String query,
    bool vegOnly = false,
  });

  Future<Result<McpCartDto>> createOrUpdateCart({
    required String addressId,
    required String kitchenId,
    required List<McpCartLineInput> items,
  });

  Future<Result<McpOrderDto>> placeOrder({
    required String cartId,
    required String paymentReference,
    String? deliveryNote,
  });

  Future<Result<McpOrderStatusDto>> getOrderStatus({required String orderId});

  Future<Result<List<McpAddressDto>>> manageAddress({
    required McpAddressAction action,
    McpAddressDto? address,
  });
}

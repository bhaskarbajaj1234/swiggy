/// Compile-time environment configuration supplied via `--dart-define`.
///
/// No secrets or fabricated production endpoints are embedded here.
/// When [useMockMcp] is `false`, [mcpBaseUrl] must point at your real
/// Swiggy MCP Streamable HTTP / JSON-RPC endpoint.
class Env {
  const Env._();

  static const bool useMockMcp = bool.fromEnvironment(
    'USE_MOCK_MCP',
    defaultValue: true,
  );

  static const bool demoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: true,
  );

  static const String mcpBaseUrl = String.fromEnvironment(
    'MCP_BASE_URL',
    defaultValue: 'https://mcp.swiggy.com/food',
  );

  static const String mcpAuthToken = String.fromEnvironment(
    'MCP_AUTH_TOKEN',
    defaultValue: '',
  );

  static const int mcpTimeoutMs = int.fromEnvironment(
    'MCP_TIMEOUT_MS',
    defaultValue: 8000,
  );

  static const int mcpMaxRetries = int.fromEnvironment(
    'MCP_MAX_RETRIES',
    defaultValue: 2,
  );

  /// Official Swiggy Food MCP (`https://mcp.swiggy.com/food`) tool names.
  static const String toolDiscoverKitchens = String.fromEnvironment(
    'MCP_TOOL_DISCOVER_KITCHENS',
    defaultValue: 'search_restaurants',
  );

  static const String toolGetKitchenMenu = String.fromEnvironment(
    'MCP_TOOL_GET_KITCHEN_MENU',
    defaultValue: 'get_restaurant_menu',
  );

  static const String toolSearchMenuItems = String.fromEnvironment(
    'MCP_TOOL_SEARCH_MENU_ITEMS',
    defaultValue: 'search_menu',
  );

  static const String toolUpdateCart = String.fromEnvironment(
    'MCP_TOOL_UPDATE_CART',
    defaultValue: 'update_food_cart',
  );

  static const String toolPlaceOrder = String.fromEnvironment(
    'MCP_TOOL_PLACE_ORDER',
    defaultValue: 'place_food_order',
  );

  static const String toolGetOrderStatus = String.fromEnvironment(
    'MCP_TOOL_GET_ORDER_STATUS',
    defaultValue: 'track_food_order',
  );

  static const String toolManageAddress = String.fromEnvironment(
    'MCP_TOOL_MANAGE_ADDRESS',
    defaultValue: 'get_addresses',
  );

  static bool get hasRealMcpConfig =>
      mcpBaseUrl.trim().isNotEmpty && mcpBaseUrl.startsWith('http');
}

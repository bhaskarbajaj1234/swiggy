# Swiggy MCP Integration Mapping

> **Important:** The prompt's Swiggy MCP tool specification placeholder was empty. To avoid fabricating official Swiggy MCP tool names or response schemas, every tool name below is a **configurable placeholder** controlled via `--dart-define=MCP_TOOL_*` in `lib/core/config/env.dart`.

| App Feature | SwiggyMcpClient Method | Configurable Tool Name (`Env`) | Domain Logic / Overlay Merged |
| --- | --- | --- | --- |
| Today's Kitchens list & filters | `discoverKitchens` | `discover_kitchens` | Verified High-Protein counts from `NutritionCatalog` |
| Kitchen Detail menu | `getKitchenMenu` | `get_kitchen_menu` | Macros, calories, tier badge, and threshold check via `NutritionCatalog` + `McpKitchenMapper` |
| Voice meal search & fallback lookup | `searchMenuItems` | `search_menu_items` | Tier/low-carb & dietary filtering in `VoiceAssistantService` |
| Redeem meal cart preview | `createOrUpdateCart` | `create_or_update_cart` | "₹0 to pay" & `1.0` / `1.5` credit calculation in `CartScreen` / `PassRedemptionService` |
| Place meal order | `placeOrder` | `place_order` | `payment_reference: "MEAL_PASS:<id>"`; credit deduction in `PassRedemptionService` |
| Live order tracking | `getOrderStatus` | `get_order_status` | Polled every 4s in `OrderTrackingScreen`; updates `OrderStatusStepper` |
| Hostel & campus address management | `manageAddress` | `manage_address` | List/create/update hostel addresses via MCP |

## Why nutrition data is separate

`McpMenuItemDto` in `lib/core/mcp/mcp_dtos.dart` intentionally contains **no macro fields and no protein tag**, mirroring real-world restaurant APIs where structured macro declarations are not guaranteed. Instead:

1. `NutritionCatalog` stores kitchen-declared protein, carbs, fat, calories, and claimed tier.
2. SQLite table `nutrition_overrides` persists any edits made in the Cloud Kitchen Portal.
3. `McpKitchenMapper.mapMenuItem()` merges the MCP menu item with its `NutritionInfo` overlay.
4. `NutritionInfo.effectiveTier` enforces `protein >= 30g` and `carbs <= 30g` before exposing the High-Protein Low-Carb tier to the UI.

## Observability

Toggle **Settings → Powered by Swiggy MCP debug panel** (enabled by default in `DEMO_MODE=true`) to inspect the last 30 MCP calls: tool name, latency in ms, mock vs live transport, and success/error details.

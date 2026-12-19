# Decisions & Trade-offs

1. **Swiggy MCP specification placeholder**
   - The prompt left `[PASTE SWIGGY MCP DOCS / TOOL LIST HERE]` empty and forbade fabricating Swiggy API endpoints, tool names, or response shapes.
   - Decision: Built a strict, configurable JSON-RPC 2.0 / Streamable HTTP adapter (`HttpSwiggyMcpClient`) supporting both `application/json` and SSE (`text/event-stream`) responses, plus `MockSwiggyMcpClient`. All tool names (`discover_kitchens`, `get_kitchen_menu`, `search_menu_items`, `create_or_update_cart`, `place_order`, `get_order_status`, `manage_address`) are documented as configurable placeholders in `lib/core/config/env.dart` (`--dart-define=MCP_TOOL_*`) and are never claimed to be official Swiggy MCP tool names.

2. **Meal Pass redemption isolation (`PassRedemptionService`)**
   - Swiggy MCP handles discovery, menu fetch, search, cart creation, order placement, order tracking, and hostel addresses.
   - Prepaid credit balances, 1.5-credit deductions, scheduled credit reservations/releases, Protein Boost top-ups, and renewal rollover (max 2 unused credits) are our own domain logic inside `PassRedemptionService`. At checkout, the order is submitted to MCP with `payment_reference: "MEAL_PASS:<pass_id>"` and credits decrement locally.

3. **Half-credit integer unit model**
   - Credits are stored as integer **half-credit units** (`creditHalfUnits`) in SQLite and domain models to avoid IEEE-754 floating-point drift when repeatedly subtracting `1.5` credits (`3` half-units).
   - Standard = `2` half-units (`1.0` credit, ₹150 price cap, ₹125 kitchen payout).
   - High-Protein Low-Carb = `3` half-units (`1.5` credits, ₹220 price cap, ₹185 kitchen payout).
   - Display formatting lives exclusively in `Formatters.creditsFromHalfUnits()`.

4. **Nutrition overlay (`NutritionCatalog`) instead of fabricated MCP fields**
   - `McpMenuItemDto` intentionally omits macros and tier tags.
   - Kitchen-declared protein, carbs, fat, calories, and claimed tier live in `NutritionCatalog` (`lib/features/kitchens/data/nutrition_catalog.dart`), backed by SQLite overrides from the Cloud Kitchen portal, and are merged inside `McpKitchenMapper`.

5. **High-Protein Low-Carb domain invariant**
   - Default thresholds live in one file (`lib/core/config/meal_tiers.dart`): `protein >= 30g` and `carbs <= 30g`.
   - Enforced in both `NutritionInfo.effectiveTier` (mapper/UI level) and `LocalKitchenPortalRepository.saveMenuItemOverride()` (persistence/editor level). Kitchens cannot publish a non-qualifying item as High-Protein.

6. **Local state management without `build_runner` codegen**
   - Uses `flutter_riverpod` (`^2.6.1`) with plain immutable Dart classes and `AsyncNotifier`/`StateNotifier` so the project builds cleanly out of the box with zero generated-file drift.

7. **Voice assistant (`IntentParser` abstraction)**
   - Uses `speech_to_text` + `flutter_tts` with a text fallback and quick-prompt chips for emulator/quiet-room demos.
   - Default parser is `RuleBasedIntentParser` supporting English and Hinglish, meal tiers (`standard` / `highProtein`), low-carb filters, and mandatory confirmation gating (`requiresConfirmation = true`) for every paid or destructive action (`orderMeal`, `scheduleMeal`, `skipMeal`, `pausePass`). An LLM parser can swap in behind `IntentParser`.

8. **Transparent AI demand forecast (`DemandForecastService`)**
   - Implemented in pure Dart (`StatisticalDemandForecastService`) using EWMA (`α = 0.28`), weekday seasonality across 90 days of seeded history, and context factors (exam week, holiday/weekend, rainy weather, pre-booked scheduled orders floor), forecasted separately per tier.
   - High-Protein seeded data peaks Mon–Thu (gym days) and dips Sat–Sun; Standard dips ~18% on Fri–Sun.

9. **Local SQLite seeding & demo ergonomics**
   - First launch seeds 4 delivered historical orders from this month (so the Profile monthly protein metric is immediately meaningful) plus 90 days of per-item, per-tier demand history across all 8 kitchens.
   - Mock MCP delays are tuned to 300–520 ms so skeletons appear naturally and demo videos feel crisp.
   - Mock OTP accepts any code (prefilled `1234`) so reviewers can jump into either Student or Cloud Kitchen role in one tap.

10. **Android/iOS only, no web target**
    - Scaffolded strictly with `--platforms android,ios`. No `dart:html` or web code paths.

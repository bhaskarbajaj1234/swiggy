# Swiggy Stay

A mobile-first Flutter prototype (Android & iOS) for **Swiggy Stay** — a prepaid monthly meal pass for hostel students (and later working professionals), featuring two meal tiers inside one pass wallet:

- **Standard tier**: ₹150 price cap, **1.0 credit** (`2` half-credit units)
- **High-Protein Low-Carb tier**: ₹220 price cap, **1.5 credits** (`3` half-credit units), domain-enforced threshold (`protein ≥ 30g` and `carbs ≤ 30g`)

Predictable monthly spend for students, assured daily demand for cloud kitchens, higher retention for Swiggy, and a fitness-oriented tier that lifts ARPU.

## Architecture

```mermaid
flowchart LR
  UI["Flutter UI (Student & Kitchen Roles)"] --> Providers["Riverpod Controllers"]
  Providers --> Domain["Domain Services<br/>(PassRedemptionService, ScheduleService,<br/>DemandForecastService, IntentParser)"]
  Providers --> Repos["Repositories"]
  Repos --> MCP["SwiggyMcpClient"]
  MCP --> Mock["MockSwiggyMcpClient<br/>(USE_MOCK_MCP=true)"]
  MCP --> Http["HttpSwiggyMcpClient<br/>(JSON-RPC 2.0 / Streamable HTTP)"]
  Repos --> Mapper["McpKitchenMapper"]
  Catalog["NutritionCatalog Overlay"] --> Mapper
  Repos --> SQLite["SQLite (sqflite)<br/>pass, orders, schedule, 90d history"]
```

### Folder structure

- `lib/core/config/` — `env.dart`, `plans.dart`, `meal_tiers.dart`
- `lib/core/mcp/` — `SwiggyMcpClient`, `HttpSwiggyMcpClient`, `MockSwiggyMcpClient`, `mcp_dtos.dart`, `mcp_call_log.dart`
- `lib/core/theme/` — `design_tokens.dart`, `app_theme.dart` (light & dark, Plus Jakarta Sans)
- `lib/core/widgets/` — reusable components (`PassCard`, `KitchenCard`, `MealTile`, `CreditBadge`, `MacroChip`, `TierBadge`, `ProteinBoostCard`, `OrderStatusStepper`, `ScheduleSlotCard`, `ForecastChart`, `VoiceSheet`, `McpDebugPill`, skeletons, empty/error states)
- `lib/core/persistence/` — `app_database.dart`, `seed_data.dart`
- `lib/features/<feature>/{data,domain,presentation}/` — `auth`, `meal_pass`, `kitchens`, `orders`, `schedule`, `voice`, `profile`, `kitchen_portal`

## Setup & Run

Requires Flutter stable (built and verified on **Flutter 3.47.9 / Dart 3.13.7**). Targets **Android and iOS only** (no web target).

```bash
flutter pub get
flutter run
```

### `--dart-define` flags

| Flag | Default | Purpose |
| --- | --- | --- |
| `USE_MOCK_MCP` | `true` | Selects `MockSwiggyMcpClient` vs `HttpSwiggyMcpClient` |
| `DEMO_MODE` | `true` | Enables the MCP debug pill by default |
| `MCP_BASE_URL` | `""` | Streamable HTTP / JSON-RPC 2.0 Swiggy MCP endpoint |
| `MCP_AUTH_TOKEN` | `""` | Optional Bearer token for the MCP server |
| `MCP_TIMEOUT_MS` | `8000` | Per-request timeout in milliseconds |
| `MCP_MAX_RETRIES` | `2` | Exponential backoff retries for 429/5xx/timeouts |
| `MCP_TOOL_*` | see `env.dart` | Override any placeholder tool name to match production MCP |

### Switching from Mock MCP to Real MCP

No UI or domain code changes are required. Run with:

```bash
flutter run \
  --dart-define=USE_MOCK_MCP=false \
  --dart-define=MCP_BASE_URL=https://<your-swiggy-mcp-host>/mcp \
  --dart-define=MCP_AUTH_TOKEN=<token> \
  --dart-define=MCP_TOOL_DISCOVER_KITCHENS=<actual_tool_name>
```

> **Note:** Because no Swiggy MCP specification was pasted into the prompt, this prototype uses clearly documented, configurable placeholder tool names in `Env` rather than fabricated Swiggy API URLs or tool names. See [docs/MCP_MAPPING.md](docs/MCP_MAPPING.md) and [DECISIONS.md](DECISIONS.md).

## Quality Checks

```bash
dart format .
flutter analyze
flutter test
```

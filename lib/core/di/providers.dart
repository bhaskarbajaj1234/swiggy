import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/env.dart';
import '../mcp/http_swiggy_mcp_client.dart';
import '../mcp/mcp_call_log.dart';
import '../mcp/mcp_dtos.dart';
import '../mcp/mock_swiggy_mcp_client.dart';
import '../mcp/swiggy_mcp_client.dart';
import '../persistence/app_database.dart';
import '../../features/auth/data/local_auth_repository.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/kitchen_portal/data/local_kitchen_portal_repository.dart';
import '../../features/kitchen_portal/domain/repositories/kitchen_portal_repository.dart';
import '../../features/kitchen_portal/domain/services/demand_forecast_service.dart';
import '../../features/kitchen_portal/domain/services/statistical_demand_forecast_service.dart';
import '../../features/kitchens/data/mcp_kitchen_mapper.dart';
import '../../features/kitchens/data/mcp_kitchen_repository.dart';
import '../../features/kitchens/data/nutrition_catalog.dart';
import '../../features/kitchens/domain/repositories/kitchen_repository.dart';
import '../../features/meal_pass/data/local_pass_repository.dart';
import '../../features/meal_pass/domain/repositories/pass_repository.dart';
import '../../features/meal_pass/domain/services/pass_redemption_service.dart';
import '../../features/orders/data/hybrid_order_repository.dart';
import '../../features/orders/domain/repositories/order_repository.dart';
import '../../features/schedule/data/local_schedule_repository.dart';
import '../../features/schedule/domain/repositories/schedule_repository.dart';
import '../../features/schedule/domain/services/notification_service.dart';
import '../../features/schedule/domain/services/schedule_service.dart';
import '../../features/voice/domain/services/intent_parser.dart';
import '../../features/voice/domain/services/rule_based_intent_parser.dart';
import '../../features/voice/domain/services/voice_assistant_service.dart';

/// Overridden in `main()` after opening SQLite and SharedPreferences.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('appDatabaseProvider must be overridden'),
);

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Settings persisted via SharedPreferences.
class AppSettings {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.light,
    this.notificationsEnabled = true,
    this.showMcpDebugOverlay = true,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final bool showMcpDebugOverlay;

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    bool? showMcpDebugOverlay,
  }) => AppSettings(
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    showMcpDebugOverlay: showMcpDebugOverlay ?? this.showMcpDebugOverlay,
  );
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._prefs)
    : super(
        AppSettings(
          locale: Locale(_prefs.getString('locale') ?? 'en'),
          themeMode: _prefs.getBool('dark_mode') == true
              ? ThemeMode.dark
              : ThemeMode.light,
          notificationsEnabled: _prefs.getBool('notifications') ?? true,
          showMcpDebugOverlay: _prefs.getBool('mcp_debug') ?? Env.demoMode,
        ),
      );

  final SharedPreferences _prefs;

  void setLocale(Locale locale) {
    state = state.copyWith(locale: locale);
    _prefs.setString('locale', locale.languageCode);
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _prefs.setBool('dark_mode', mode == ThemeMode.dark);
  }

  void setNotifications(bool enabled) {
    state = state.copyWith(notificationsEnabled: enabled);
    _prefs.setBool('notifications', enabled);
  }

  void setMcpDebug(bool enabled) {
    state = state.copyWith(showMcpDebugOverlay: enabled);
    _prefs.setBool('mcp_debug', enabled);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
      (ref) => AppSettingsNotifier(ref.watch(sharedPreferencesProvider)),
    );

// MCP layer — single config switch (`USE_MOCK_MCP` dart-define)
final mcpCallLogProvider =
    StateNotifierProvider<McpCallLogNotifier, List<McpCallLogEntry>>(
      (ref) => McpCallLogNotifier(),
    );

final swiggyMcpClientProvider = Provider<SwiggyMcpClient>((ref) {
  final callLog = ref.read(mcpCallLogProvider.notifier);
  if (Env.useMockMcp) {
    return MockSwiggyMcpClient(callLog: callLog);
  }
  return HttpSwiggyMcpClient(callLog: callLog);
});

// Nutrition overlay + mapper
final nutritionCatalogProvider = Provider<NutritionCatalog>(
  (ref) => NutritionCatalog(),
);

final mcpKitchenMapperProvider = Provider<McpKitchenMapper>(
  (ref) =>
      McpKitchenMapper(nutritionCatalog: ref.watch(nutritionCatalogProvider)),
);

// Repositories
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => LocalAuthRepository(ref.watch(appDatabaseProvider)),
);

final passRepositoryProvider = Provider<PassRepository>(
  (ref) => LocalPassRepository(ref.watch(appDatabaseProvider)),
);

final kitchenRepositoryProvider = Provider<KitchenRepository>(
  (ref) => McpKitchenRepository(
    mcpClient: ref.watch(swiggyMcpClientProvider),
    mapper: ref.watch(mcpKitchenMapperProvider),
  ),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => LocalScheduleRepository(ref.watch(appDatabaseProvider)),
);

final kitchenPortalRepositoryProvider = Provider<KitchenPortalRepository>(
  (ref) => LocalKitchenPortalRepository(
    database: ref.watch(appDatabaseProvider),
    nutritionCatalog: ref.watch(nutritionCatalogProvider),
  ),
);

// Domain services
final passRedemptionServiceProvider = Provider<PassRedemptionService>(
  (ref) => PassRedemptionService(repository: ref.watch(passRepositoryProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => HybridOrderRepository(
    mcpClient: ref.watch(swiggyMcpClientProvider),
    passService: ref.watch(passRedemptionServiceProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

final scheduleServiceProvider = Provider<ScheduleService>(
  (ref) => ScheduleService(
    repository: ref.watch(scheduleRepositoryProvider),
    passService: ref.watch(passRedemptionServiceProvider),
    notifications: ref.watch(notificationServiceProvider),
  ),
);

final intentParserProvider = Provider<IntentParser>(
  (ref) => const RuleBasedIntentParser(),
);

final voiceAssistantServiceProvider = Provider<VoiceAssistantService>(
  (ref) => VoiceAssistantService(
    intentParser: ref.watch(intentParserProvider),
    kitchenRepository: ref.watch(kitchenRepositoryProvider),
    passService: ref.watch(passRedemptionServiceProvider),
    orderRepository: ref.watch(orderRepositoryProvider),
    scheduleService: ref.watch(scheduleServiceProvider),
  ),
);

final demandForecastServiceProvider = Provider<DemandForecastService>(
  (ref) => const StatisticalDemandForecastService(),
);

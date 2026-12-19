import '../../../../core/errors/result.dart';
import '../../../../core/mcp/mcp_dtos.dart';
import '../../../../core/mcp/swiggy_mcp_client.dart';
import '../../auth/domain/models/user_profile.dart';
import '../domain/models/kitchen.dart';
import '../domain/repositories/kitchen_repository.dart';
import 'mcp_kitchen_mapper.dart';

/// Repository combining Swiggy MCP discovery/menu calls with our local
/// `NutritionCatalog` overlay via [McpKitchenMapper].
class McpKitchenRepository implements KitchenRepository {
  McpKitchenRepository({required this.mcpClient, required this.mapper});

  final SwiggyMcpClient mcpClient;
  final McpKitchenMapper mapper;

  final Map<String, String> _kitchenNameCache = {};

  @override
  Future<Result<List<Kitchen>>> discoverKitchens({
    required String addressId,
    String? query,
    bool vegOnly = false,
  }) async {
    final res = await mcpClient.discoverKitchens(
      addressId: addressId,
      query: query,
      vegOnly: vegOnly,
    );
    if (res.isError) return Err(res.failureOrNull!);

    final dtos = res.dataOrNull ?? const [];
    final kitchens = <Kitchen>[];
    for (final dto in dtos) {
      _kitchenNameCache[dto.id] = dto.name;
      // Count verified High-Protein items in our NutritionCatalog overlay
      // without issuing extra MCP calls per card on initial list load.
      final hpCount = await _estimateHighProteinCount(dto.id);
      kitchens.add(mapper.mapKitchen(dto, highProteinCount: hpCount));
    }
    return Success(kitchens);
  }

  Future<int> _estimateHighProteinCount(String kitchenId) async {
    final prefix = switch (kitchenId) {
      'k_macrobox' => 'm_mb_',
      'k_protein_republic' => 'm_pr_',
      'k_clean_fuel' => 'm_cf_',
      'k_tandoor_tiffin' => 'm_tt_',
      'k_millet_bowl' => 'm_ml_',
      'k_gharana' => 'm_gh_',
      'k_south_spice' => 'm_ss_',
      'k_curry_craft' => 'm_cc_',
      _ => '${kitchenId}_',
    };
    final snapshot = mapper.nutritionCatalog.snapshot();
    return snapshot.entries
        .where(
          (e) =>
              e.key.startsWith(prefix) &&
              e.value.effectiveTier.id == 'high_protein',
        )
        .length;
  }

  @override
  Future<Result<List<MenuItem>>> getKitchenMenu({
    required String kitchenId,
    required String kitchenName,
  }) async {
    _kitchenNameCache[kitchenId] = kitchenName;
    final res = await mcpClient.getKitchenMenu(kitchenId: kitchenId);
    return res.map(
      (dtos) => dtos
          .map((d) => mapper.mapMenuItem(d, kitchenName: kitchenName))
          .toList(),
    );
  }

  @override
  Future<Result<List<MenuItem>>> searchMenuItems({
    required String addressId,
    required String query,
    bool vegOnly = false,
  }) async {
    final res = await mcpClient.searchMenuItems(
      addressId: addressId,
      query: query,
      vegOnly: vegOnly,
    );
    return res.map(
      (dtos) => dtos
          .map(
            (d) => mapper.mapMenuItem(
              d,
              kitchenName: _kitchenNameCache[d.kitchenId] ?? 'Partner Kitchen',
            ),
          )
          .toList(),
    );
  }

  @override
  Future<Result<List<HostelAddress>>> listAddresses() async {
    final res = await mcpClient.manageAddress(action: McpAddressAction.list);
    return res.map((list) => list.map(mapper.mapAddress).toList());
  }

  @override
  Future<Result<List<HostelAddress>>> saveAddress(
    HostelAddress address, {
    bool isNew = false,
  }) async {
    final res = await mcpClient.manageAddress(
      action: isNew ? McpAddressAction.create : McpAddressAction.update,
      address: mapper.toAddressDto(address),
    );
    return res.map((list) => list.map(mapper.mapAddress).toList());
  }
}

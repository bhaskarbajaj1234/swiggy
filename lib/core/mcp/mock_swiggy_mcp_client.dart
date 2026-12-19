import 'dart:async';

import '../config/env.dart';
import '../errors/result.dart';
import 'mcp_call_log.dart';
import 'mcp_dtos.dart';
import 'swiggy_mcp_client.dart';

/// Deterministic offline mock mirroring the Swiggy MCP tool contract.
///
/// Simulates realistic 320–560ms latency for smooth demo recordings and logs
/// every call to [callLog] so the debug panel stays accurate.
class MockSwiggyMcpClient implements SwiggyMcpClient {
  MockSwiggyMcpClient({
    required this.callLog,
    this.simulatedDelay = const Duration(milliseconds: 380),
  }) {
    _addresses.addAll(defaultAddresses);
  }

  final McpCallLogNotifier callLog;
  final Duration simulatedDelay;

  final List<McpAddressDto> _addresses = [];
  final Map<String, McpOrderDto> _orders = {};
  final Map<String, DateTime> _orderPlacedAt = {};
  int _cartCounter = 100;
  int _orderCounter = 5000;

  @override
  bool get isMock => true;

  Future<void> _delayAndLog(
    String toolName, {
    int extraMs = 0,
    bool succeeded = true,
    String? errorMessage,
  }) async {
    final totalMs = simulatedDelay.inMilliseconds + extraMs;
    if (totalMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: totalMs));
    }
    callLog.record(
      McpCallLogEntry(
        toolName: toolName,
        latencyMs: totalMs,
        succeeded: succeeded,
        isMock: true,
        timestamp: DateTime.now(),
        errorMessage: errorMessage,
      ),
    );
  }

  @override
  Future<Result<List<McpKitchenDto>>> discoverKitchens({
    required String addressId,
    String? query,
    bool vegOnly = false,
  }) async {
    await _delayAndLog(Env.toolDiscoverKitchens, extraMs: 60);
    var list = List<McpKitchenDto>.from(seededKitchens);
    if (vegOnly) {
      list = list.where((k) => k.isVegOnly).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list.where((k) {
        if (k.name.toLowerCase().contains(q)) return true;
        if (k.cuisines.any((c) => c.toLowerCase().contains(q))) return true;
        final menu = seededMenuItems.where((m) => m.kitchenId == k.id);
        return menu.any(
          (m) =>
              m.name.toLowerCase().contains(q) ||
              m.description.toLowerCase().contains(q),
        );
      }).toList();
    }
    return Success(list);
  }

  @override
  Future<Result<List<McpMenuItemDto>>> getKitchenMenu({
    required String kitchenId,
  }) async {
    await _delayAndLog(Env.toolGetKitchenMenu, extraMs: 40);
    final items = seededMenuItems
        .where((item) => item.kitchenId == kitchenId)
        .toList();
    if (items.isEmpty) {
      return const Err(
        NotFoundFailure(message: 'No menu published for this kitchen today.'),
      );
    }
    return Success(items);
  }

  @override
  Future<Result<List<McpMenuItemDto>>> searchMenuItems({
    required String addressId,
    required String query,
    bool vegOnly = false,
  }) async {
    await _delayAndLog(Env.toolSearchMenuItems, extraMs: 80);
    final q = query.trim().toLowerCase();
    final items = seededMenuItems.where((item) {
      if (vegOnly && item.dietaryTag != 'veg' && item.dietaryTag != 'jain') {
        return false;
      }
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();
    return Success(items);
  }

  @override
  Future<Result<McpCartDto>> createOrUpdateCart({
    required String addressId,
    required String kitchenId,
    required List<McpCartLineInput> items,
  }) async {
    await _delayAndLog(Env.toolUpdateCart, extraMs: 20);
    var subtotal = 0;
    for (final line in items) {
      final menuItem = seededMenuItems.firstWhere(
        (m) => m.id == line.itemId,
        orElse: () => const McpMenuItemDto(
          id: 'unknown',
          kitchenId: 'unknown',
          name: 'Meal',
          description: '',
          priceInr: 150,
          dietaryTag: 'veg',
          category: 'Meals',
          isAvailable: true,
        ),
      );
      subtotal += menuItem.priceInr * line.quantity;
    }
    _cartCounter++;
    return Success(
      McpCartDto(
        cartId: 'mcp_cart_$_cartCounter',
        kitchenId: kitchenId,
        addressId: addressId,
        subtotalInr: subtotal,
        deliveryFeeInr: 0,
        taxesInr: 0,
        items: items,
      ),
    );
  }

  @override
  Future<Result<McpOrderDto>> placeOrder({
    required String cartId,
    required String paymentReference,
    String? deliveryNote,
  }) async {
    await _delayAndLog(Env.toolPlaceOrder, extraMs: 140);
    _orderCounter++;
    final now = DateTime.now();
    final orderId = 'STAY-$_orderCounter';
    final order = McpOrderDto(
      orderId: orderId,
      kitchenId: 'k_macrobox',
      status: 'placed',
      placedAtIso: now.toIso8601String(),
      etaMinutes: 24,
      deliveryPartnerName: 'Ramesh K.',
      paymentReference: paymentReference,
    );
    _orders[orderId] = order;
    _orderPlacedAt[orderId] = now;
    return Success(order);
  }

  @override
  Future<Result<McpOrderStatusDto>> getOrderStatus({
    required String orderId,
  }) async {
    await _delayAndLog(Env.toolGetOrderStatus, extraMs: -80);
    final placedAt = _orderPlacedAt[orderId];
    final elapsedSec = placedAt == null
        ? 0
        : DateTime.now().difference(placedAt).inSeconds;
    final (status, eta) = switch (elapsedSec) {
      < 6 => ('placed', 24),
      < 14 => ('preparing', 18),
      < 24 => ('out_for_delivery', 7),
      _ => ('delivered', 0),
    };
    return Success(
      McpOrderStatusDto(
        orderId: orderId,
        status: status,
        etaMinutes: eta,
        updatedAtIso: DateTime.now().toIso8601String(),
        deliveryPartnerName:
            _orders[orderId]?.deliveryPartnerName ?? 'Ramesh K.',
      ),
    );
  }

  @override
  Future<Result<List<McpAddressDto>>> manageAddress({
    required McpAddressAction action,
    McpAddressDto? address,
  }) async {
    await _delayAndLog(Env.toolManageAddress, extraMs: -60);
    switch (action) {
      case McpAddressAction.list:
        return Success(List.unmodifiable(_addresses));
      case McpAddressAction.create:
        if (address != null) {
          _addresses.add(address);
        }
        return Success(List.unmodifiable(_addresses));
      case McpAddressAction.update:
        if (address != null) {
          final idx = _addresses.indexWhere((a) => a.id == address.id);
          if (idx >= 0) {
            _addresses[idx] = address;
          } else {
            _addresses.add(address);
          }
        }
        return Success(List.unmodifiable(_addresses));
    }
  }

  static const List<McpAddressDto> defaultAddresses = [
    McpAddressDto(
      id: 'addr_hostel_b',
      label: 'Hostel Block B',
      line1: 'Room 314, Aravali Boys Hostel, Gate 2',
      hostelName: 'Aravali Hostel — Block B',
      campus: 'HSR Tech Campus',
      latitude: 12.9121,
      longitude: 77.6446,
      landmark: 'Near badminton court',
    ),
    McpAddressDto(
      id: 'addr_pg_kora',
      label: 'Stanza Living PG',
      line1: '4th Block, 18th Main Road',
      hostelName: 'Stanza Living — Oslo House',
      campus: 'Koramangala Campus',
      latitude: 12.9352,
      longitude: 77.6245,
      landmark: 'Opposite BDA Complex',
    ),
    McpAddressDto(
      id: 'addr_girls_a',
      label: 'Narmada Hostel',
      line1: 'Tower A, Floor 2, South Ring Road',
      hostelName: 'Narmada Women’s Hostel',
      campus: 'Indiranagar Annex',
      latitude: 12.9716,
      longitude: 77.6412,
      landmark: 'Beside library gate',
    ),
  ];

  static const List<McpKitchenDto> seededKitchens = [
    McpKitchenDto(
      id: 'k_macrobox',
      name: 'MacroBox Kitchen',
      area: 'HSR Sector 2',
      cuisines: ['High-Protein Bowls', 'Continental', 'North Indian'],
      rating: 4.6,
      etaMinutes: 22,
      fixedMealPriceInr: 150,
      isVegOnly: false,
      isOpen: true,
      distanceKm: 1.1,
    ),
    McpKitchenDto(
      id: 'k_protein_republic',
      name: 'Protein Republic',
      area: 'Koramangala 4th Block',
      cuisines: ['Grilled Bowls', 'Keto-Friendly', 'Salads'],
      rating: 4.7,
      etaMinutes: 26,
      fixedMealPriceInr: 150,
      isVegOnly: false,
      isOpen: true,
      distanceKm: 1.8,
    ),
    McpKitchenDto(
      id: 'k_clean_fuel',
      name: 'Clean Fuel Co.',
      area: 'HSR Sector 1',
      cuisines: ['Fitness Thalis', 'Egg Bowls', 'Low-Carb'],
      rating: 4.5,
      etaMinutes: 20,
      fixedMealPriceInr: 145,
      isVegOnly: false,
      isOpen: true,
      distanceKm: 0.9,
    ),
    McpKitchenDto(
      id: 'k_tandoor_tiffin',
      name: 'Tandoor & Tiffin Co.',
      area: 'BTM Layout 2nd Stage',
      cuisines: ['Punjabi', 'Thalis', 'Tandoor'],
      rating: 4.4,
      etaMinutes: 24,
      fixedMealPriceInr: 140,
      isVegOnly: false,
      isOpen: true,
      distanceKm: 1.4,
    ),
    McpKitchenDto(
      id: 'k_millet_bowl',
      name: 'Millet & Bowl Lab',
      area: 'HSR Sector 4',
      cuisines: ['Healthy Veg', 'South Indian', 'Jain Options'],
      rating: 4.6,
      etaMinutes: 21,
      fixedMealPriceInr: 145,
      isVegOnly: true,
      isOpen: true,
      distanceKm: 1.0,
    ),
    McpKitchenDto(
      id: 'k_gharana',
      name: 'Gharana Home Meals',
      area: 'Agara Lake Road',
      cuisines: ['Homestyle', 'North Indian', 'Jain'],
      rating: 4.3,
      etaMinutes: 25,
      fixedMealPriceInr: 135,
      isVegOnly: true,
      isOpen: true,
      distanceKm: 1.5,
    ),
    McpKitchenDto(
      id: 'k_south_spice',
      name: 'South Spice Route',
      area: 'Bellandur Gate',
      cuisines: ['South Indian', 'Kerala', 'Rice Bowls'],
      rating: 4.5,
      etaMinutes: 23,
      fixedMealPriceInr: 140,
      isVegOnly: true,
      isOpen: true,
      distanceKm: 1.9,
    ),
    McpKitchenDto(
      id: 'k_curry_craft',
      name: 'Curry Craft Express',
      area: 'Sarjapur Outer Ring',
      cuisines: ['Biryani', 'Curries', 'Combos'],
      rating: 4.2,
      etaMinutes: 29,
      fixedMealPriceInr: 150,
      isVegOnly: false,
      isOpen: true,
      distanceKm: 2.3,
    ),
  ];

  /// 38 items across 8 kitchens (4–5 per kitchen).
  /// Macros/tier tags are merged from `NutritionCatalog`, NOT embedded here.
  static const List<McpMenuItemDto> seededMenuItems = [
    // 1. MacroBox Kitchen (5 items — 3 High-Protein)
    McpMenuItemDto(
      id: 'm_mb_1',
      kitchenId: 'k_macrobox',
      name: 'Herb Grilled Chicken Bowl',
      description: 'Char-grilled chicken breast, sauteed broccoli, zucchini, and garlic herb jus.',
      priceInr: 220,
      dietaryTag: 'non_veg',
      category: 'Bowls',
      isAvailable: true,
      availableQty: 32,
    ),
    McpMenuItemDto(
      id: 'm_mb_2',
      kitchenId: 'k_macrobox',
      name: 'Smoked Paneer & Greens Box',
      description: 'Low-fat malai paneer cubes tossed in peppercorn glaze with roasted greens.',
      priceInr: 215,
      dietaryTag: 'veg',
      category: 'Bowls',
      isAvailable: true,
      availableQty: 26,
    ),
    McpMenuItemDto(
      id: 'm_mb_3',
      kitchenId: 'k_macrobox',
      name: 'Pepper Egg White Bhurji Platter',
      description: 'Spiced egg-white scramble with grilled mushrooms and cucumber-mint slaw.',
      priceInr: 205,
      dietaryTag: 'egg',
      category: 'Breakfast & Bowls',
      isAvailable: true,
      availableQty: 24,
    ),
    McpMenuItemDto(
      id: 'm_mb_4',
      kitchenId: 'k_macrobox',
      name: 'Homestyle Dal Khichdi Bowl',
      description: 'Comforting moong dal and rice khichdi with tadka ghee, curd, and papad.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Comfort Meals',
      isAvailable: true,
      availableQty: 45,
    ),
    McpMenuItemDto(
      id: 'm_mb_5',
      kitchenId: 'k_macrobox',
      name: 'Classic Rajma Chawal Box',
      description: 'Slow-cooked Jammu rajma over steamed basmati with onion-pickle side.',
      priceInr: 150,
      dietaryTag: 'veg',
      category: 'Comfort Meals',
      isAvailable: true,
      availableQty: 40,
    ),

    // 2. Protein Republic (5 items — 3 High-Protein)
    McpMenuItemDto(
      id: 'm_pr_1',
      kitchenId: 'k_protein_republic',
      name: 'Tandoori Chicken Breast Salad',
      description: 'Smoky tandoori chicken over crunchy romaine, bell peppers, and yogurt dill dressing.',
      priceInr: 220,
      dietaryTag: 'non_veg',
      category: 'Salads',
      isAvailable: true,
      availableQty: 28,
    ),
    McpMenuItemDto(
      id: 'm_pr_2',
      kitchenId: 'k_protein_republic',
      name: 'Lemon Butter Fish & Greens',
      description: 'Pan-seared basa fillet with lemon caper butter, asparagus, and green beans.',
      priceInr: 220,
      dietaryTag: 'non_veg',
      category: 'Mains',
      isAvailable: true,
      availableQty: 18,
    ),
    McpMenuItemDto(
      id: 'm_pr_3',
      kitchenId: 'k_protein_republic',
      name: 'Roasted Tofu & Edamame Bowl',
      description: 'Crispy sesame tofu, shelled edamame, bok choy, and chilli-soy vinaigrette.',
      priceInr: 210,
      dietaryTag: 'veg',
      category: 'Bowls',
      isAvailable: true,
      availableQty: 22,
    ),
    McpMenuItemDto(
      id: 'm_pr_4',
      kitchenId: 'k_protein_republic',
      name: 'Pesto Pasta Box',
      description:
          'Penne tossed in basil walnut pesto with cherry tomatoes and olives.',
      priceInr: 150,
      dietaryTag: 'veg',
      category: 'Pasta',
      isAvailable: true,
      availableQty: 30,
    ),
    McpMenuItemDto(
      id: 'm_pr_5',
      kitchenId: 'k_protein_republic',
      name: 'Chicken Keema Pav Combo',
      description: 'Minced spiced chicken curry served with two toasted whole-wheat pavs.',
      priceInr: 150,
      dietaryTag: 'non_veg',
      category: 'Combos',
      isAvailable: true,
      availableQty: 35,
    ),

    // 3. Clean Fuel Co. (5 items — 2 High-Protein)
    McpMenuItemDto(
      id: 'm_cf_1',
      kitchenId: 'k_clean_fuel',
      name: 'Boiled Egg & Chicken Tikka Box',
      description: 'Double egg whites, charcoal chicken tikka, and roasted cauliflower florets.',
      priceInr: 215,
      dietaryTag: 'non_veg',
      category: 'Fitness Box',
      isAvailable: true,
      availableQty: 30,
    ),
    McpMenuItemDto(
      id: 'm_cf_2',
      kitchenId: 'k_clean_fuel',
      name: 'Soya Chunks & Spinach Stir-Fry',
      description: 'High-protein soya nuggets sautéed with garlic spinach and toasted cumin.',
      priceInr: 195,
      dietaryTag: 'veg',
      category: 'Fitness Box',
      isAvailable: true,
      availableQty: 34,
    ),
    McpMenuItemDto(
      id: 'm_cf_3',
      kitchenId: 'k_clean_fuel',
      name: 'Masala Oats & Egg Bowl',
      description:
          'Warm savoury oats topped with two soft-boiled eggs and coriander.',
      priceInr: 140,
      dietaryTag: 'egg',
      category: 'Breakfast',
      isAvailable: true,
      availableQty: 40,
    ),
    McpMenuItemDto(
      id: 'm_cf_4',
      kitchenId: 'k_clean_fuel',
      name: 'Chana Masala Roti Meal',
      description:
          'Tangy Amritsari chole with three soft phulkas and green chutney.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 45,
    ),
    McpMenuItemDto(
      id: 'm_cf_5',
      kitchenId: 'k_clean_fuel',
      name: 'Kadai Veg Tiffin',
      description: 'Mixed seasonal vegetables in kadai gravy with jeera rice and 2 rotis.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 38,
    ),

    // 4. Tandoor & Tiffin Co. (5 items — 2 High-Protein)
    McpMenuItemDto(
      id: 'm_tt_1',
      kitchenId: 'k_tandoor_tiffin',
      name: 'Malai Chicken Tikka Platter',
      description: 'Eight tender skewers with mint chutney and crunchy onion-cabbage salad.',
      priceInr: 220,
      dietaryTag: 'non_veg',
      category: 'Tandoor',
      isAvailable: true,
      availableQty: 26,
    ),
    McpMenuItemDto(
      id: 'm_tt_2',
      kitchenId: 'k_tandoor_tiffin',
      name: 'Charred Paneer Tikka Salad',
      description: 'Smoky tandoori paneer skewers tossed with peppers and lemon dressing.',
      priceInr: 210,
      dietaryTag: 'veg',
      category: 'Tandoor',
      isAvailable: true,
      availableQty: 24,
    ),
    McpMenuItemDto(
      id: 'm_tt_3',
      kitchenId: 'k_tandoor_tiffin',
      name: 'Dal Makhani & Lachha Thali',
      description: 'Creamy overnight dal makhani, 2 whole-wheat parathas, raita, and salad.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 50,
    ),
    McpMenuItemDto(
      id: 'm_tt_4',
      kitchenId: 'k_tandoor_tiffin',
      name: 'Home-Style Chicken Curry Thali',
      description:
          'Desi chicken curry with 2 tandoori rotis, steamed rice, and salad.',
      priceInr: 150,
      dietaryTag: 'non_veg',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 42,
    ),
    McpMenuItemDto(
      id: 'm_tt_5',
      kitchenId: 'k_tandoor_tiffin',
      name: 'Egg Curry Rice Box',
      description:
          'Two masala boiled eggs in onion-tomato gravy over fragrant rice.',
      priceInr: 140,
      dietaryTag: 'egg',
      category: 'Combos',
      isAvailable: true,
      availableQty: 36,
    ),

    // 5. Millet & Bowl Lab (5 items — 2 High-Protein)
    McpMenuItemDto(
      id: 'm_ml_1',
      kitchenId: 'k_millet_bowl',
      name: 'Soya & Paneer Power Bowl',
      description: 'Tandoori soya chunks, grilled cottage cheese, and sautéed French beans.',
      priceInr: 210,
      dietaryTag: 'veg',
      category: 'Power Bowls',
      isAvailable: true,
      availableQty: 25,
    ),
    McpMenuItemDto(
      id: 'm_ml_2',
      kitchenId: 'k_millet_bowl',
      name: 'Greek Yogurt & Roasted Chana Jain Box',
      description: 'Thick hung-curd herb dip, spiced roasted paneer, cucumber, and seeds (no onion/garlic).',
      priceInr: 215,
      dietaryTag: 'jain',
      category: 'Power Bowls',
      isAvailable: true,
      availableQty: 20,
    ),
    McpMenuItemDto(
      id: 'm_ml_3',
      kitchenId: 'k_millet_bowl',
      name: 'Ragi Idli & Sambar Box',
      description: 'Four soft finger-millet idlis with piping hot lentil sambar and coconut chutney.',
      priceInr: 135,
      dietaryTag: 'veg',
      category: 'South Indian',
      isAvailable: true,
      availableQty: 40,
    ),
    McpMenuItemDto(
      id: 'm_ml_4',
      kitchenId: 'k_millet_bowl',
      name: 'Foxtail Millet Bisi Bele Bath',
      description: 'Slow-cooked millet and lentil stew topped with roasted cashews and boondi.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Bowls',
      isAvailable: true,
      availableQty: 36,
    ),
    McpMenuItemDto(
      id: 'm_ml_5',
      kitchenId: 'k_millet_bowl',
      name: 'Jain Lauki Chana Dal Thali',
      description: 'Light no-onion-garlic bottle gourd curry, chana dal, 3 phulkas, and rice.',
      priceInr: 145,
      dietaryTag: 'jain',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 28,
    ),

    // 6. Gharana Home Meals (4 items — Standard only)
    McpMenuItemDto(
      id: 'm_gh_1',
      kitchenId: 'k_gharana',
      name: 'Daily Comfort Veg Thali',
      description: 'Yellow dal tadka, seasonal sabzi, 3 ghee phulkas, steamed rice, and salad.',
      priceInr: 135,
      dietaryTag: 'veg',
      category: 'Thalis',
      isAvailable: true,
      availableQty: 60,
    ),
    McpMenuItemDto(
      id: 'm_gh_2',
      kitchenId: 'k_gharana',
      name: 'Aloo Gobhi & Paratha Box',
      description: 'Dry spiced cauliflower and potato with 2 whole-wheat parathas and curd.',
      priceInr: 135,
      dietaryTag: 'veg',
      category: 'Combos',
      isAvailable: true,
      availableQty: 40,
    ),
    McpMenuItemDto(
      id: 'm_gh_3',
      kitchenId: 'k_gharana',
      name: 'Jain Paneer Bhurji Meal',
      description: 'Crumbled paneer in tomato-jeera gravy (no onion/garlic) with 3 phulkas.',
      priceInr: 145,
      dietaryTag: 'jain',
      category: 'Jain Meals',
      isAvailable: true,
      availableQty: 30,
    ),
    McpMenuItemDto(
      id: 'm_gh_4',
      kitchenId: 'k_gharana',
      name: 'Kadhi Pakora Chawal',
      description: 'Tangy besan kadhi with soft pakoras over steamed rice and red chilli tadka.',
      priceInr: 130,
      dietaryTag: 'veg',
      category: 'Comfort Meals',
      isAvailable: true,
      availableQty: 45,
    ),

    // 7. South Spice Route (4 items — Standard only)
    McpMenuItemDto(
      id: 'm_ss_1',
      kitchenId: 'k_south_spice',
      name: 'Ghee Podi Dosa Meal',
      description:
          'Two crisp podi-dusted dosas with sambar and trio of fresh chutneys.',
      priceInr: 140,
      dietaryTag: 'veg',
      category: 'South Indian',
      isAvailable: true,
      availableQty: 45,
    ),
    McpMenuItemDto(
      id: 'm_ss_2',
      kitchenId: 'k_south_spice',
      name: 'Malabar Veg Kurma & Appam',
      description:
          'Two lacy appams paired with mild coconut-milk vegetable kurma.',
      priceInr: 145,
      dietaryTag: 'veg',
      category: 'Kerala',
      isAvailable: true,
      availableQty: 32,
    ),
    McpMenuItemDto(
      id: 'm_ss_3',
      kitchenId: 'k_south_spice',
      name: 'Curd Rice & Fryums Bowl',
      description:
          'Tempered pomegranate curd rice with mango pickle and crispy sundal.',
      priceInr: 125,
      dietaryTag: 'veg',
      category: 'Rice Bowls',
      isAvailable: true,
      availableQty: 50,
    ),
    McpMenuItemDto(
      id: 'm_ss_4',
      kitchenId: 'k_south_spice',
      name: 'Lemon Rice & Poriyal Combo',
      description: 'Zesty peanut lemon rice served with beans coconut poriyal and papad.',
      priceInr: 130,
      dietaryTag: 'veg',
      category: 'Rice Bowls',
      isAvailable: true,
      availableQty: 40,
    ),

    // 8. Curry Craft Express (5 items — Standard only)
    McpMenuItemDto(
      id: 'm_cc_1',
      kitchenId: 'k_curry_craft',
      name: 'Hyderabadi Veg Dum Biryani',
      description: 'Fragrant saffron basmati layered with spiced veggies, mirchi salan, and raita.',
      priceInr: 150,
      dietaryTag: 'veg',
      category: 'Biryani',
      isAvailable: true,
      availableQty: 42,
    ),
    McpMenuItemDto(
      id: 'm_cc_2',
      kitchenId: 'k_curry_craft',
      name: 'Classic Chicken Dum Biryani',
      description:
          'Single-serve slow-cooked chicken biryani with raita and salan.',
      priceInr: 150,
      dietaryTag: 'non_veg',
      category: 'Biryani',
      isAvailable: true,
      availableQty: 48,
    ),
    McpMenuItemDto(
      id: 'm_cc_3',
      kitchenId: 'k_curry_craft',
      name: 'Butter Chicken & 2 Butter Rotis',
      description:
          'Velvety tomato-cashew chicken curry with soft tandoori rotis.',
      priceInr: 150,
      dietaryTag: 'non_veg',
      category: 'Curries',
      isAvailable: true,
      availableQty: 35,
    ),
    McpMenuItemDto(
      id: 'm_cc_4',
      kitchenId: 'k_curry_craft',
      name: 'Egg Masala & Jeera Rice',
      description:
          'Two seared eggs simmered in spiced onion gravy with fragrant rice.',
      priceInr: 140,
      dietaryTag: 'egg',
      category: 'Combos',
      isAvailable: true,
      availableQty: 36,
    ),
    McpMenuItemDto(
      id: 'm_cc_5',
      kitchenId: 'k_curry_craft',
      name: 'Paneer Butter Masala Bowl',
      description: 'Creamy paneer cubes over jeera pulao with pickled onions.',
      priceInr: 150,
      dietaryTag: 'veg',
      category: 'Curries',
      isAvailable: true,
      availableQty: 38,
    ),
  ];
}

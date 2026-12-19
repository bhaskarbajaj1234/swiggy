import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swiggy_stay/core/mcp/http_swiggy_mcp_client.dart';
import 'package:swiggy_stay/core/mcp/mcp_call_log.dart';
import 'package:swiggy_stay/core/mcp/mcp_dtos.dart';
import 'package:swiggy_stay/core/mcp/mock_swiggy_mcp_client.dart';

void main() {
  group('MockSwiggyMcpClient', () {
    test('discovers 8 kitchens and logs tool calls', () async {
      final log = McpCallLogNotifier();
      final client = MockSwiggyMcpClient(
        callLog: log,
        simulatedDelay: Duration.zero,
      );

      final res = await client.discoverKitchens(addressId: 'addr_hostel_b');
      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull, hasLength(8));
      expect(log.state.first.toolName, 'search_restaurants');
      expect(log.state.first.succeeded, isTrue);
    });

    test('filters veg-only kitchens and places/tracks an order', () async {
      final log = McpCallLogNotifier();
      final client = MockSwiggyMcpClient(
        callLog: log,
        simulatedDelay: Duration.zero,
      );

      final vegRes = await client.discoverKitchens(
        addressId: 'addr_hostel_b',
        vegOnly: true,
      );
      expect(vegRes.dataOrNull!.every((k) => k.isVegOnly), isTrue);

      final cart = await client.createOrUpdateCart(
        addressId: 'addr_hostel_b',
        kitchenId: 'k_macrobox',
        items: const [McpCartLineInput(itemId: 'm_mb_1', quantity: 1)],
      );
      expect(cart.isSuccess, isTrue);

      final order = await client.placeOrder(
        cartId: cart.dataOrNull!.cartId,
        paymentReference: 'MEAL_PASS:test',
      );
      expect(order.isSuccess, isTrue);

      final status = await client.getOrderStatus(
        orderId: order.dataOrNull!.orderId,
      );
      expect(status.dataOrNull!.status, 'placed');
    });
  });

  group('HttpSwiggyMcpClient', () {
    test('fails fast when MCP_BASE_URL is empty', () async {
      final log = McpCallLogNotifier();
      final client = HttpSwiggyMcpClient(callLog: log, baseUrl: '');

      final res = await client.discoverKitchens(addressId: 'addr_1');
      expect(res.isError, isTrue);
      expect(res.failureOrNull!.code, 'missing_endpoint');
      expect(log.state.first.succeeded, isFalse);
    });

    test('parses SSE streamable HTTP response and retries 503', () async {
      var attempts = 0;
      final mockHttp = MockClient((request) async {
        attempts++;
        if (attempts == 1) {
          return http.Response('Service Unavailable', 503);
        }
        final payload = jsonEncode({
          'jsonrpc': '2.0',
          'id': 1,
          'result': {
            'structuredContent': {
              'kitchens': [
                {
                  'id': 'k_live_1',
                  'name': 'Live Test Kitchen',
                  'area': 'HSR',
                  'cuisines': ['Bowls'],
                  'rating': 4.8,
                  'eta_minutes': 20,
                  'fixed_meal_price_inr': 150,
                  'is_veg_only': true,
                  'is_open': true,
                  'distance_km': 0.8,
                },
              ],
            },
          },
        });
        return http.Response('event: message\ndata: $payload\n\n', 200);
      });

      final log = McpCallLogNotifier();
      final client = HttpSwiggyMcpClient(
        callLog: log,
        httpClient: mockHttp,
        baseUrl: 'https://example.invalid/mcp',
        maxRetries: 2,
      );

      final res = await client.discoverKitchens(addressId: 'addr_1');
      expect(attempts, 2);
      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.first.name, 'Live Test Kitchen');
      expect(log.state.first.isMock, isFalse);
    });
  });
}

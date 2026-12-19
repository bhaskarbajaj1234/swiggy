import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../errors/result.dart';
import '../logger/app_logger.dart';
import 'mcp_call_log.dart';
import 'mcp_dtos.dart';
import 'swiggy_mcp_client.dart';

/// Real JSON-RPC 2.0 / Streamable HTTP Swiggy MCP client.
///
/// Supports both `application/json` and SSE (`text/event-stream`) responses,
/// Bearer token authentication, configurable timeouts, and exponential backoff
/// retries on transient transport or 5xx/429 errors.
class HttpSwiggyMcpClient implements SwiggyMcpClient {
  HttpSwiggyMcpClient({
    required this.callLog,
    http.Client? httpClient,
    String? baseUrl,
    String? authToken,
    Duration? timeout,
    int? maxRetries,
  }) : _http = httpClient ?? http.Client(),
       _baseUrl = baseUrl ?? Env.mcpBaseUrl,
       _authToken = authToken ?? Env.mcpAuthToken,
       _timeout = timeout ?? const Duration(milliseconds: Env.mcpTimeoutMs),
       _maxRetries = maxRetries ?? Env.mcpMaxRetries;

  final McpCallLogNotifier callLog;
  final http.Client _http;
  final String _baseUrl;
  final String _authToken;
  final Duration _timeout;
  final int _maxRetries;
  int _requestId = 0;

  @override
  bool get isMock => false;

  @override
  Future<Result<List<McpKitchenDto>>> discoverKitchens({
    required String addressId,
    String? query,
    bool vegOnly = false,
  }) async {
    final res = await _callTool(
      Env.toolDiscoverKitchens,
      arguments: {
        'address_id': addressId,
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
        'veg_only': vegOnly,
      },
    );
    return res.map((payload) {
      final list = payload['kitchens'] as List<dynamic>? ?? const [];
      return list
          .map((e) => McpKitchenDto.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  @override
  Future<Result<List<McpMenuItemDto>>> getKitchenMenu({
    required String kitchenId,
  }) async {
    final res = await _callTool(
      Env.toolGetKitchenMenu,
      arguments: {'kitchen_id': kitchenId},
    );
    return res.map((payload) {
      final list = payload['items'] as List<dynamic>? ?? const [];
      return list
          .map((e) => McpMenuItemDto.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  @override
  Future<Result<List<McpMenuItemDto>>> searchMenuItems({
    required String addressId,
    required String query,
    bool vegOnly = false,
  }) async {
    final res = await _callTool(
      Env.toolSearchMenuItems,
      arguments: {
        'address_id': addressId,
        'query': query.trim(),
        'veg_only': vegOnly,
      },
    );
    return res.map((payload) {
      final list = payload['items'] as List<dynamic>? ?? const [];
      return list
          .map((e) => McpMenuItemDto.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  @override
  Future<Result<McpCartDto>> createOrUpdateCart({
    required String addressId,
    required String kitchenId,
    required List<McpCartLineInput> items,
  }) async {
    final res = await _callTool(
      Env.toolUpdateCart,
      arguments: {
        'address_id': addressId,
        'kitchen_id': kitchenId,
        'items': items.map((e) => e.toJson()).toList(),
      },
    );
    return res.map(McpCartDto.fromJson);
  }

  @override
  Future<Result<McpOrderDto>> placeOrder({
    required String cartId,
    required String paymentReference,
    String? deliveryNote,
  }) async {
    final res = await _callTool(
      Env.toolPlaceOrder,
      arguments: {
        'cart_id': cartId,
        'payment_reference': paymentReference,
        if (deliveryNote != null && deliveryNote.isNotEmpty)
          'delivery_note': deliveryNote,
      },
    );
    return res.map(McpOrderDto.fromJson);
  }

  @override
  Future<Result<McpOrderStatusDto>> getOrderStatus({
    required String orderId,
  }) async {
    final res = await _callTool(
      Env.toolGetOrderStatus,
      arguments: {'order_id': orderId},
    );
    return res.map(McpOrderStatusDto.fromJson);
  }

  @override
  Future<Result<List<McpAddressDto>>> manageAddress({
    required McpAddressAction action,
    McpAddressDto? address,
  }) async {
    final res = await _callTool(
      Env.toolManageAddress,
      arguments: {
        'action': action.name,
        if (address != null) 'address': address.toJson(),
      },
    );
    return res.map((payload) {
      final list = payload['addresses'] as List<dynamic>? ?? const [];
      return list
          .map((e) => McpAddressDto.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  Future<Result<Map<String, dynamic>>> _callTool(
    String toolName, {
    required Map<String, dynamic> arguments,
  }) async {
    if (_baseUrl.trim().isEmpty) {
      const msg =
          'MCP_BASE_URL is not configured. Provide it via --dart-define or '
          'keep USE_MOCK_MCP=true for demo mode.';
      callLog.record(
        McpCallLogEntry(
          toolName: toolName,
          latencyMs: 0,
          succeeded: false,
          isMock: false,
          timestamp: DateTime.now(),
          errorMessage: msg,
        ),
      );
      return const Err(McpFailure(message: msg, code: 'missing_endpoint'));
    }

    final sw = Stopwatch()..start();
    final id = ++_requestId;
    final body = jsonEncode({
      'jsonrpc': '2.0',
      'id': id,
      'method': 'tools/call',
      'params': {'name': toolName, 'arguments': arguments},
    });

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json, text/event-stream',
      if (_authToken.isNotEmpty) 'Authorization': 'Bearer $_authToken',
    };

    McpFailure? lastFailure;
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final response = await _http
            .post(Uri.parse(_baseUrl), headers: headers, body: body)
            .timeout(_timeout);

        if (response.statusCode == 429 || response.statusCode >= 500) {
          lastFailure = McpFailure(
            toolName: toolName,
            code: 'http_${response.statusCode}',
            message: 'MCP server returned HTTP ${response.statusCode}.',
            isRetryable: true,
          );
          if (attempt < _maxRetries) {
            await _backoff(attempt);
            continue;
          }
          break;
        }

        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastFailure = McpFailure(
            toolName: toolName,
            code: 'http_${response.statusCode}',
            message: 'MCP request rejected (${response.statusCode}).',
            isRetryable: false,
          );
          break;
        }

        final parsed = _decodeResponse(response.body);
        if (parsed.containsKey('error')) {
          final errObj = parsed['error'] as Map<String, dynamic>?;
          lastFailure = McpFailure(
            toolName: toolName,
            code: errObj?['code']?.toString() ?? 'jsonrpc_error',
            message: errObj?['message']?.toString() ?? 'MCP tool call failed.',
          );
          break;
        }

        final resultObj = parsed['result'] as Map<String, dynamic>? ?? parsed;
        final payload = _unwrapToolContent(resultObj);
        sw.stop();
        callLog.record(
          McpCallLogEntry(
            toolName: toolName,
            latencyMs: sw.elapsedMilliseconds,
            succeeded: true,
            isMock: false,
            timestamp: DateTime.now(),
          ),
        );
        return Success(payload);
      } on TimeoutException catch (e) {
        lastFailure = McpFailure(
          toolName: toolName,
          code: 'timeout',
          message: 'MCP request timed out after ${_timeout.inSeconds}s.',
          isRetryable: true,
          cause: e,
        );
        if (attempt < _maxRetries) {
          await _backoff(attempt);
          continue;
        }
      } on FormatException catch (e) {
        lastFailure = McpFailure(
          toolName: toolName,
          code: 'invalid_json',
          message: 'Malformed JSON received from MCP server.',
          cause: e,
        );
        break;
      } catch (e, st) {
        AppLogger.error('MCP', 'Unexpected failure calling $toolName', e, st);
        lastFailure = McpFailure(
          toolName: toolName,
          code: 'transport_error',
          message: 'Unable to reach Swiggy MCP server.',
          isRetryable: true,
          cause: e,
        );
        if (attempt < _maxRetries) {
          await _backoff(attempt);
          continue;
        }
      }
    }

    sw.stop();
    final failure =
        lastFailure ??
        McpFailure(
          toolName: toolName,
          message: 'MCP call failed without details.',
        );
    callLog.record(
      McpCallLogEntry(
        toolName: toolName,
        latencyMs: sw.elapsedMilliseconds,
        succeeded: false,
        isMock: false,
        timestamp: DateTime.now(),
        errorMessage: failure.message,
      ),
    );
    return Err(failure);
  }

  /// Parses standard JSON or Streamable HTTP SSE (`data: {...}`) payloads.
  Map<String, dynamic> _decodeResponse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('event:') || trimmed.startsWith('data:')) {
      final dataLines = trimmed
          .split('\n')
          .where((l) => l.startsWith('data:'))
          .map((l) => l.substring(5).trim())
          .where((l) => l.isNotEmpty && l != '[DONE]');
      if (dataLines.isEmpty) {
        throw const FormatException('Empty SSE event stream from MCP server');
      }
      return jsonDecode(dataLines.last) as Map<String, dynamic>;
    }
    return jsonDecode(trimmed) as Map<String, dynamic>;
  }

  /// Extracts JSON object from MCP `content: [{type: "text", text: "..."}]`
  /// or `structuredContent` when present.
  Map<String, dynamic> _unwrapToolContent(Map<String, dynamic> resultObj) {
    if (resultObj['structuredContent'] is Map<String, dynamic>) {
      return resultObj['structuredContent'] as Map<String, dynamic>;
    }
    final content = resultObj['content'];
    if (content is List && content.isNotEmpty) {
      final first = content.first;
      if (first is Map<String, dynamic> && first['text'] is String) {
        final decoded = jsonDecode(first['text'] as String);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    }
    return resultObj;
  }

  Future<void> _backoff(int attempt) {
    final ms = (250 * pow(2, attempt)).toInt();
    return Future<void>.delayed(Duration(milliseconds: ms));
  }
}

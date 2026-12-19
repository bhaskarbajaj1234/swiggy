import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mcp_dtos.dart';

/// Ring buffer capturing recent MCP tool calls for the dev debug panel.
class McpCallLogNotifier extends StateNotifier<List<McpCallLogEntry>> {
  McpCallLogNotifier({this.maxEntries = 30}) : super(const []);

  final int maxEntries;

  void record(McpCallLogEntry entry) {
    final next = [entry, ...state];
    state = next.length > maxEntries ? next.sublist(0, maxEntries) : next;
  }

  void clear() {
    state = const [];
  }
}

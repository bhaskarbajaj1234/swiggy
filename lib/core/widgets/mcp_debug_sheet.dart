import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
import '../theme/design_tokens.dart';
import '../utils/formatters.dart';

/// Compact dev-only badge that opens the Swiggy MCP call log sheet.
class McpDebugPill extends ConsumerWidget {
  const McpDebugPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(appSettingsProvider).showMcpDebugOverlay;
    if (!enabled) return const SizedBox.shrink();

    final logs = ref.watch(mcpCallLogProvider);
    final isMock = ref.watch(swiggyMcpClientProvider).isMock;
    final last = logs.isEmpty ? null : logs.first;

    return Semantics(
      button: true,
      label: 'Open Swiggy MCP debug panel',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => const _McpDebugSheet(),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1D1A),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: last == null || last.succeeded
                      ? const Color(0xFF34D399)
                      : const Color(0xFFF87171),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                isMock ? 'MCP · Mock' : 'MCP · Live',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (last != null) ...[
                const SizedBox(width: 5),
                Text(
                  '${last.latencyMs}ms',
                  style: const TextStyle(
                    color: Color(0xFFD6CEC4),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _McpDebugSheet extends ConsumerWidget {
  const _McpDebugSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(mcpCallLogProvider);
    final isMock = ref.watch(swiggyMcpClientProvider).isMock;

    return SafeArea(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Powered by Swiggy MCP',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          isMock
                              ? 'Deterministic mock adapter (USE_MOCK_MCP=true)'
                              : 'Streamable HTTP JSON-RPC adapter (live)',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(mcpCallLogProvider.notifier).clear(),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
            const Divider(),
            if (logs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: Text('No MCP calls recorded yet.')),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final e = logs[index];
                    return Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            e.succeeded
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            size: 18,
                            color: e.succeeded
                                ? AppColors.veg
                                : AppColors.danger,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.toolName,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                Text(
                                  e.errorMessage ??
                                      '${Formatters.timeHm(e.timestamp)} · ${e.isMock ? 'mock' : 'http'}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${e.latencyMs} ms',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/di/providers.dart';
import '../../../core/theme/design_tokens.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.translate_rounded),
                  title: const Text('Language'),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('EN')),
                      ButtonSegment(value: 'hi', label: Text('हिं')),
                    ],
                    selected: {settings.locale.languageCode},
                    onSelectionChanged: (s) =>
                        notifier.setLocale(Locale(s.first)),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark theme'),
                  value: settings.themeMode == ThemeMode.dark,
                  onChanged: (v) => notifier.setThemeMode(
                    v ? ThemeMode.dark : ThemeMode.light,
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Evening meal reminders'),
                  subtitle: const Text(
                    'Notify at 8:00 PM before scheduled meals',
                  ),
                  value: settings.notificationsEnabled,
                  onChanged: notifier.setNotifications,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.bug_report_outlined),
                  title: const Text('Powered by Swiggy MCP debug panel'),
                  subtitle: const Text(
                    Env.useMockMcp
                        ? 'Currently using deterministic mock MCP adapter'
                        : 'Currently using live HTTP JSON-RPC adapter',
                  ),
                  value: settings.showMcpDebugOverlay,
                  onChanged: notifier.setMcpDebug,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

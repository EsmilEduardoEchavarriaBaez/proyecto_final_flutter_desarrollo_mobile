import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_settings_provider.dart';
import '../../../../core/debug/outage_simulation_switch.dart';
import '../../../../l10n/l10n.dart';
import '../../../connectivity/presentation/widgets/connectivity_indicator.dart';

/// Pantalla de ajustes: tema, idioma y herramientas de depuración.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.settingsAppearanceSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto),
                label: Text(l10n.settingsThemeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode),
                label: Text(l10n.settingsThemeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode),
                label: Text(l10n.settingsThemeDark),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (selection) =>
                notifier.setThemeMode(selection.first),
          ),
          const SizedBox(height: 24),
          Text(l10n.settingsLanguageSection, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'system',
                label: Text(l10n.settingsLanguageSystem),
              ),
              ButtonSegment(
                value: 'es',
                label: Text(l10n.settingsLanguageSpanish),
              ),
              ButtonSegment(
                value: 'en',
                label: Text(l10n.settingsLanguageEnglish),
              ),
            ],
            selected: {settings.localeCode ?? 'system'},
            onSelectionChanged: (selection) {
              final value = selection.first;
              notifier.setLocaleCode(value == 'system' ? null : value);
            },
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            Text(l10n.settingsDebugSection, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            const ConnectivityStatusTile(),
            const OutageSimulationSwitch(),
          ],
        ],
      ),
    );
  }
}

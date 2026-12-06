import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
import '../pages/settings_page.dart';

/// Botón «Ajustes» en el `AppBar` que abre [SettingsPage].
class SettingsActionButton extends StatelessWidget {
  const SettingsActionButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = Theme.of(context).colorScheme.onSurface;

    return TextButton.icon(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
      style: TextButton.styleFrom(foregroundColor: color),
      icon: const Icon(Icons.settings, size: 20),
      label: Text(l10n.navSettings),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../pokemon/domain/entities/sync_status.dart';
import '../../../pokemon/presentation/providers/pokemon_catalog_providers.dart';
import '../../../pokemon/presentation/providers/service_status_provider.dart';
import '../../domain/entities/connectivity_status.dart';
import '../providers/connectivity_provider.dart';

/// Franja que indica, con icono y texto, si el dispositivo tiene conexión.
///
/// Se coloca una sola vez en `MaterialApp.builder` (ver `app.dart`), por eso
/// aparece en todas las pantallas.
class ConnectivityIndicator extends ConsumerWidget {
  const ConnectivityIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `value` es `null` durante el instante inicial en que aún no se conoce
    // el estado de la red.

    final service = ref.watch();
    final syncing = ref.watch(catalogSyncProvider).isLoading;

    final (label, icon, color) = switch ((service, syncing)) {
      (ServiceStatus.offline, _) => (
          'Sin conexión · datos locales',
          Icons.wifi_off,
          Colors.red.shade800,
        ),
      (ServiceStatus.serviceUnavailable, _) => (
          'Servicio no disponible · datos locales',
          Icons.warning_amber_rounded,
          Colors.orange.shade900,
        ),
      (ServiceStatus.online, true) => (
          'Sincronizando… puedes seguir navegando',
          Icons.sync,
          Colors.blue.shade800,
        ),
      (ServiceStatus.online, false) => (
          'En línea · actualizado',
          Icons.wifi,
          Colors.green.shade800,
        ),
      (ServiceStatus.verifying, _) => (
          'Comprobando conexión…',
          Icons.wifi_find,
          Colors.grey.shade700,
        ),
      // Cubre cualquier otro caso no especificado explícitamente.
      _ => (
          'Estado desconocido',
          Icons.help_outline,
          Colors.blueGrey,
        ),
    };

    return Semantics(
      liveRegion: true,
      excludeSemantics: true,
      label: 'Estado de conexión: $label',
      child: Material(
        color: color,
        // SafeArea evita que el contenido quede debajo de la barra de gestos.
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

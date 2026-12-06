import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../pokemon/domain/entities/sync_status.dart';
import '../../../pokemon/presentation/providers/catalog_sync_info_provider.dart';
import '../../../pokemon/presentation/providers/service_status_provider.dart';

/// Información visual y semántica del estado actual de conexión y sync.
typedef _StatusPresentation = ({
  String label,
  String subtitle,
  IconData icon,
  Color color,
  bool isLoading,
});

_StatusPresentation _describeStatus(
  ServiceStatus service,
  CatalogSyncInfo syncInfo,
) {
  final lastSync = syncInfo.lastSuccessAt;
  final subtitle = lastSync == null
      ? 'Datos locales · sin sincronizar'
      : 'Datos locales · última sync ${_formatTime(lastSync)}';

  final (label, icon, color, isLoading) = switch ((service, syncInfo.state)) {
    (ServiceStatus.offline, _) => (
      'Sin conexión · datos locales',
      Icons.wifi_off,
      Colors.red.shade700,
      false,
    ),
    (ServiceStatus.serviceUnavailable, _) => (
      'Servicio no disponible · datos locales',
      Icons.warning_amber_rounded,
      Colors.orange.shade800,
      false,
    ),
    (ServiceStatus.online, SyncState.syncing) => (
      'Sincronizando… puedes seguir navegando',
      Icons.sync,
      Colors.blue.shade700,
      true,
    ),
    (ServiceStatus.online, SyncState.waitingRetry) => (
      'Reintentando conexión… datos locales',
      Icons.sync_problem,
      Colors.orange.shade800,
      true,
    ),
    (ServiceStatus.online, _) => (
      'En línea · actualizado',
      Icons.wifi,
      Colors.green.shade700,
      false,
    ),
    (ServiceStatus.verifying, _) => (
      'Comprobando conexión…',
      Icons.wifi_find,
      Colors.grey.shade600,
      true,
    ),
  };

  return (
    label: label,
    subtitle: subtitle,
    icon: icon,
    color: color,
    isLoading: isLoading,
  );
}

/// Indicador compacto en el `AppBar` al lado de Ajustes:
/// - En línea y actualizado: icono Wi-Fi verde.
/// - Sin conexión / servicio no disponible: Wi-Fi tachado rojo / alerta naranja.
/// - Sincronizando / verificando: circulito de carga pequeño.
///
/// Al tocarlo muestra el detalle completo con texto y última sincronización.
class ConnectivityIndicator extends ConsumerWidget {
  const ConnectivityIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(serviceStatusProvider);
    final syncInfo = ref.watch(catalogSyncInfoProvider);
    final info = _describeStatus(service, syncInfo);

    return Semantics(
      liveRegion: true,
      button: true,
      label: 'Estado de conexión: ${info.label}. ${info.subtitle}',
      child: Tooltip(
        message: '${info.label}\n${info.subtitle}',
        child: IconButton(
          onPressed: () => _showDetails(context, info),
          icon: info.isLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: info.color,
                  ),
                )
              : Icon(info.icon, color: info.color, size: 22),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, _StatusPresentation info) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(info.icon, color: info.color),
        title: Text(info.label),
        content: Text(info.subtitle, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Fila informativa para mostrar el estado completo y última sync en Ajustes.
class ConnectivityStatusTile extends ConsumerWidget {
  const ConnectivityStatusTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(serviceStatusProvider);
    final syncInfo = ref.watch(catalogSyncInfoProvider);
    final info = _describeStatus(service, syncInfo);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: info.isLoading
          ? SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: info.color,
              ),
            )
          : Icon(info.icon, color: info.color),
      title: Text(info.label),
      subtitle: Text(info.subtitle),
    );
  }
}

String _formatTime(DateTime time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

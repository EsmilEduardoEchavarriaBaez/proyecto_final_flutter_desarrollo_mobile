import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../pokemon/domain/entities/sync_status.dart';
import '../../../pokemon/presentation/providers/catalog_sync_info_provider.dart';
import '../../../pokemon/presentation/providers/service_status_provider.dart';

/// Información visual y semántica del estado actual de conexión y sync.
typedef _StatusPresentation = ({
  String label,
  String shortLabel,
  String subtitle,
  IconData icon,
  Color color,
  bool isLoading,
});

_StatusPresentation _describeStatus(
  ServiceStatus service,
  CatalogSyncInfo syncInfo,
  Brightness brightness,
) {
  final isDark = brightness == Brightness.dark;
  final lastSync = syncInfo.lastSuccessAt;
  final subtitle = lastSync == null
      ? 'Datos locales · sin sincronizar'
      : 'Datos locales · última sync ${_formatTime(lastSync)}';

  final (label, shortLabel, icon, color, isLoading) = switch ((
    service,
    syncInfo.state,
  )) {
    (ServiceStatus.offline, _) => (
      'Sin conexión · datos locales',
      'Sin conexión',
      Icons.wifi_off,
      isDark ? Colors.red.shade300 : Colors.red.shade700,
      false,
    ),
    (ServiceStatus.serviceUnavailable, _) => (
      'Servicio no disponible · datos locales',
      'Sin servicio',
      Icons.warning_amber_rounded,
      isDark ? Colors.orange.shade300 : Colors.orange.shade800,
      false,
    ),
    (ServiceStatus.online, SyncState.syncing) => (
      'Sincronizando… puedes seguir navegando',
      'Sincronizando',
      Icons.sync,
      isDark ? Colors.blue.shade300 : Colors.blue.shade700,
      true,
    ),
    (ServiceStatus.online, SyncState.waitingRetry) => (
      'Reintentando conexión… datos locales',
      'Reintentando',
      Icons.sync_problem,
      isDark ? Colors.orange.shade300 : Colors.orange.shade800,
      true,
    ),
    (ServiceStatus.online, _) => (
      'En línea · actualizado',
      'En línea',
      Icons.wifi,
      isDark ? Colors.green.shade300 : Colors.green.shade700,
      false,
    ),
    (ServiceStatus.verifying, _) => (
      'Comprobando conexión…',
      'Verificando',
      Icons.wifi_find,
      isDark ? Colors.grey.shade400 : Colors.grey.shade600,
      true,
    ),
  };

  return (
    label: label,
    shortLabel: shortLabel,
    subtitle: subtitle,
    icon: icon,
    color: color,
    isLoading: isLoading,
  );
}

/// Indicador compacto en el `AppBar` con icono + etiqueta corta visible
/// (IND-05, sin depender solo del color).
///
/// Al tocarlo muestra el detalle completo con origen y última sincronización
/// (IND-04).
class ConnectivityIndicator extends ConsumerWidget {
  const ConnectivityIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(serviceStatusProvider);
    final syncInfo = ref.watch(catalogSyncInfoProvider);
    final info = _describeStatus(
      service,
      syncInfo,
      Theme.of(context).brightness,
    );

    return Semantics(
      liveRegion: true,
      button: true,
      label: 'Estado de conexión: ${info.label}. ${info.subtitle}',
      child: ExcludeSemantics(
        child: Tooltip(
          message: '${info.label}\n${info.subtitle}',
          child: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              foregroundColor: info.color,
              backgroundColor: info.color.withValues(alpha: 0.12),
              side: BorderSide(color: info.color.withValues(alpha: 0.35)),
              shape: const StadiumBorder(),
            ),
            onPressed: () => _showDetails(context, info),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (info.isLoading)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: info.color,
                    ),
                  )
                else
                  Icon(info.icon, color: info.color, size: 18),
                const SizedBox(width: 6),
                Text(
                  info.shortLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: info.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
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

/// Franja discreta que expone origen local y última actualización cuando la app
/// opera sin conexión o sin servicio (PA-03, PA-08). No bloquea la interacción.
class LocalDataStatusBanner extends ConsumerWidget {
  const LocalDataStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(serviceStatusProvider);
    if (service != ServiceStatus.offline &&
        service != ServiceStatus.serviceUnavailable) {
      return const SizedBox.shrink();
    }

    final syncInfo = ref.watch(catalogSyncInfoProvider);
    final info = _describeStatus(
      service,
      syncInfo,
      Theme.of(context).brightness,
    );
    final lastSync = syncInfo.lastSuccessAt;
    final statusText = service == ServiceStatus.offline
        ? 'Offline'
        : 'Servicio no disponible';
    final syncText = lastSync == null
        ? 'sin sincronizar'
        : 'última actualización ${_formatTime(lastSync)}';

    return Container(
      width: double.infinity,
      color: info.color.withValues(alpha: 0.12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(info.icon, size: 16, color: info.color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$statusText · Datos locales · $syncText',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: info.color,
                fontWeight: FontWeight.w600,
              ),
            ),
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
    final info = _describeStatus(
      service,
      syncInfo,
      Theme.of(context).brightness,
    );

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

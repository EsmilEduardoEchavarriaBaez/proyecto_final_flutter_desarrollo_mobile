import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sync_status.dart';
import '../../pokemon_dependencies.dart';
import 'pokemon_catalog_providers.dart';
import 'service_status_provider.dart';

/// Coordina los disparadores automáticos de sincronización y verificación de
/// integridad (`3.A4`, `OF-12`, `OF-20`):
///
/// - **Reconexión:** al volver a [ServiceStatus.online] desde offline o
///   servicio no disponible, sincroniza lo pendiente y verifica integridad
///   remoto → local (`OF-19`).
/// - **Periódico:** cada 30 minutos (solo si el servicio está en línea)
///   verifica vigencia e integridad sin agotar el límite de 100 req/hora.
final syncLifecycleProvider = Provider<void>((ref) {
  ServiceStatus? lastStableStatus;

  ref.listen<ServiceStatus>(serviceStatusProvider, (previous, next) {
    // `watchServiceStatus` siempre emite `verifying` antes de `online`, así que
    // comparamos contra el último estado estable para detectar la reconexión
    // real (PA-07, PA-09).
    if (next == ServiceStatus.verifying) return;

    final reconnected =
        next == ServiceStatus.online &&
        (lastStableStatus == ServiceStatus.offline ||
            lastStableStatus == ServiceStatus.serviceUnavailable);
    lastStableStatus = next;
    if (!reconnected) return;

    unawaited(_runReconnectionSync(ref));
  });

  final timer = Timer.periodic(const Duration(minutes: 30), (_) {
    if (ref.read(serviceStatusProvider) == ServiceStatus.online) {
      unawaited(_runPeriodicMaintenance(ref));
    }
  });
  ref.onDispose(timer.cancel);
});

Future<void> _runReconnectionSync(Ref ref) async {
  try {
    // Pasa por `catalogSyncProvider` para que el indicador global refleje
    // `Sincronizando` → `En línea` sin acción del usuario (PA-07, PA-09).
    await ref.read(catalogSyncProvider.notifier).refresh();
  } catch (_) {
    // Los fallos en segundo plano no deben interrumpir al usuario (OF-03).
  }
}

Future<void> _runPeriodicMaintenance(Ref ref) async {
  try {
    final repo = ref.read(pokemonRepositoryProvider);
    await repo.syncCatalog();
    await repo.verifyCatalogIntegrity();
    ref.invalidate(catalogSyncProvider);
  } catch (_) {
    // Los fallos en segundo plano no deben interrumpir al usuario (OF-03).
  }
}

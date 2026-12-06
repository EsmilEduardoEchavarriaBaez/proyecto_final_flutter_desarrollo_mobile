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
  ref.listen<ServiceStatus>(serviceStatusProvider, (previous, next) {
    final reconnected =
        next == ServiceStatus.online &&
        (previous == ServiceStatus.offline ||
            previous == ServiceStatus.serviceUnavailable);
    if (!reconnected) return;

    unawaited(_runBackgroundMaintenance(ref));
  });

  final timer = Timer.periodic(const Duration(minutes: 30), (_) {
    if (ref.read(serviceStatusProvider) == ServiceStatus.online) {
      unawaited(_runBackgroundMaintenance(ref));
    }
  });
  ref.onDispose(timer.cancel);
});

Future<void> _runBackgroundMaintenance(Ref ref) async {
  try {
    final repo = ref.read(pokemonRepositoryProvider);
    await repo.syncCatalog();
    await repo.verifyCatalogIntegrity();
    ref.invalidate(catalogSyncProvider);
  } catch (_) {
    // Los fallos en segundo plano no deben interrumpir al usuario (OF-03).
  }
}

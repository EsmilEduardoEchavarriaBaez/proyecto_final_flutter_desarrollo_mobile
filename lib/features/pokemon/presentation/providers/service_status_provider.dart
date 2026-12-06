import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_outage_simulator.dart';
import '../../domain/entities/sync_status.dart';
import '../../pokemon_dependencies.dart';

/// Disponibilidad real del servicio: delega en [SyncRepository.watchServiceStatus]
/// (única fuente de verdad para red + health check + anti-parpadeo).
class ServiceStatusNotifier extends Notifier<ServiceStatus> {
  StreamSubscription<ServiceStatus>? _subscription;

  @override
  ServiceStatus build() {
    final repo = ref.watch(syncRepositoryProvider);

    _subscription?.cancel();
    _subscription = repo.watchServiceStatus().listen((status) {
      state = status;
    });
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    // Si se activa o desactiva la simulación de caída (PA-08), reevalúa
    // de inmediato sin esperar un cambio de red.
    ref.listen(apiOutageSimulatorProvider, (previous, next) {
      if (previous == null || previous == next) return;
      unawaited(recheck());
    });

    return ServiceStatus.verifying;
  }

  /// Para «Reintentar» o antes de una sincronización manual.
  Future<void> recheck() async => ref.invalidateSelf();
}

final serviceStatusProvider =
    NotifierProvider<ServiceStatusNotifier, ServiceStatus>(
      ServiceStatusNotifier.new,
    );

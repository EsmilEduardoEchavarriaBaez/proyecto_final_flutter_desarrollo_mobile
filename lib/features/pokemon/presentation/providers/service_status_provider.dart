import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_health_provider.dart';
import '../../../../core/network/api_outage_simulator.dart';
import '../../../connectivity/domain/entities/connectivity_status.dart';
import '../../../connectivity/presentation/providers/connectivity_provider.dart';
import '../../domain/entities/sync_status.dart';

/// Disponibilidad real del servicio: red + salud de la API.
///
/// Solo consulta la API cuando la red aparece o vuelve (no en bucle), porque
/// cada comprobación cuenta para el límite de 100 peticiones por hora.
class ServiceStatusNotifier extends Notifier<ServiceStatus> {
  static const _settleDelay = Duration(seconds: 1);
  Timer? _timer;

  @override
  ServiceStatus build() {
    ref.onDispose(() => _timer?.cancel());

    ref.listen(connectivityStatusProvider, (previous, next) {
      final status = next.value;
      if (status == null) return;
      _timer?.cancel();
      // Espera a que la red se estabilice para evitar parpadeos (IND-06).
      _timer = Timer(_settleDelay, () => _evaluate(status));
    }, fireImmediately: true);

    // Si se activa o desactiva la simulación de caída (PA-08), reevalúa
    // de inmediato sin esperar un cambio de red.
    ref.listen(apiOutageSimulatorProvider, (previous, next) {
      if (previous == null || previous == next) return;
      _timer?.cancel();
      unawaited(recheck());
    });

    return ServiceStatus.verifying;
  }

  Future<void> _evaluate(ConnectivityStatus network) async {
    if (network == ConnectivityStatus.offline) {
      state = ServiceStatus.offline;
      return;
    }
    state = ServiceStatus.verifying;
    final reachable = await ref.read(apiHealthCheckerProvider).isApiReachable();
    state = reachable ? ServiceStatus.online : ServiceStatus.serviceUnavailable;
  }

  /// Para «Reintentar» o antes de una sincronización manual.
  Future<void> recheck() async {
    final network = ref.read(connectivityStatusProvider).value;
    if (network != null) await _evaluate(network);
  }
}

final serviceStatusProvider =
    NotifierProvider<ServiceStatusNotifier, ServiceStatus>(
      ServiceStatusNotifier.new,
    );

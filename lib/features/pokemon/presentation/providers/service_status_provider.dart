import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_health_provider.dart';
import '../../../connectivity/domain/entities/connectivity_status.dart';
import '../../../connectivity/presentation/providers/connectivity_provider.dart';
import '../../domain/entities/sync_status.dart';

/// Disponibilidad real del servicio: red + salud de la API.
///
/// Solo consulta la API cuando la red aparece o vuelve (no en bucle), porque
/// cada comprobación cuenta para el límite de 100 peticiones por hora.
class ServiceStatusProvider extends Notifier<ServiceStatus> {
  static const _setleDelay = Duration(seconds: 1);
  Timer? _timer;

  @override
  ServiceStatus build() {
    ref.onDispose(() => _timer?.cancel());

    ref.listen(connectivityStatusProvider, (previous, next) {
      final status = next.value;
      if (status == null) return;
      _timer?.cancel();

      _timer = Timer(_setleDelay, () => _evaluate(status));
    }, fireImmediately: true);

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

  Future<void> recheck() async {
    final network = ref.read(connectivityStatusProvider).value;
    if (network != null) await _evaluate(network);
  }
}

final serviceStatusProvider =
    NotifierProvider<ServiceStatusProvider, ServiceStatus>(
  ServiceStatusProvider.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_health_checker.dart';
import '../../../../core/network/api_outage_simulator.dart';
import '../../../../core/network/api_health_provider.dart';
import '../../../../core/network/graphql_api_health_checker.dart';
import '../../../../core/network/graphql_client.dart';

/// Inyección de dependencias de la funcionalidad de sincronización.
///
/// Entrega el verificador de salud de la API por su contrato.
final apiHealthCheckerProvider = Provider<ApiHealthChecker>((ref) {
  return GraphQlApiHealthChecker(
    ref.watch(graphQLClientProvider),
    isOutageSimulated: () =>
        ref.read(apiOutageSimulatorProvider).isOutageSimulated,
  );
});

extension on bool {
  get isOutageSimulated => null;
}

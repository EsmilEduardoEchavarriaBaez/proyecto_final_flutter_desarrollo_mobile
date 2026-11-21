import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_health_checker.dart';
import 'api_outage_simulator.dart';
import 'graphql_api_health_checker.dart';
import 'graphql_client.dart';

/// Verificador de salud de PokeAPI, entregado por su contrato.
final apiHealthCheckerProvider = Provider<ApiHealthChecker>((ref) {
  return GraphQlApiHealthChecker(
    ref.watch(graphQLClientProvider),
    isOutageSimulated: () => ref.read(apiOutageSimulatorProvider),
  );
});

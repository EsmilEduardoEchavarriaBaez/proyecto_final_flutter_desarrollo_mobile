import 'dart:async';

import 'package:graphql/client.dart';

import 'api_health_checker.dart';

/// Comprueba PokeAPI con una consulta mínima (`__typename`).
///
/// Cada comprobación cuenta como una petición del límite de 100 por hora:
/// debe usarse en momentos puntuales (al reconectar, antes de reintentar) y
/// no en un ciclo continuo.
class GraphQlApiHealthChecker implements ApiHealthChecker {
  GraphQlApiHealthChecker(
    this._client, {
    bool Function()? isOutageSimulated,
    Duration timeout = const Duration(seconds: 5),
  }) : _isOutageSimulated = isOutageSimulated ?? (() => false),
       _timeout = timeout;

  final GraphQLClient _client;
  final bool Function() _isOutageSimulated;
  final Duration _timeout;

  @override
  Future<bool> isApiReachable() async {
    // API caída simulada (PA-08): no se hace ninguna petición.
    if (_isOutageSimulated()) return false;

    try {
      final result = await _client
          .query(
            QueryOptions(
              document: gql('query HealthCheck { __typename }'),
              fetchPolicy: FetchPolicy.noCache,
            ),
          )
          .timeout(_timeout);
      return !result.hasException;
    } on TimeoutException {
      return false;
    } catch (_) {
      // Cualquier otro fallo (red, respuesta ilegible) significa que la API
      // no está disponible; este método nunca lanza.
      return false;
    }
  }
}

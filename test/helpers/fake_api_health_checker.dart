import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_checker.dart';

/// Health check falso: la prueba decide si la API responde.
class FakeApiHealthChecker implements ApiHealthChecker {
  FakeApiHealthChecker({this.reachable = true});

  /// Resultado de [isApiReachable]. Cámbialo antes de pump para simular caídas.
  bool reachable;

  int calls = 0;

  @override
  Future<bool> isApiReachable() async {
    calls++;
    return reachable;
  }
}

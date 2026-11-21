import 'dart:math' as math;

import '../error/failures.dart';

typedef DelayFunction = Future<void> Function(Duration duration);

/// Espera antes del reintento número [attempt] (1 = primer reintento).
///
/// Se duplica en cada intento (1 s, 2 s, 4 s...) sin pasar de [maxDelay].
Duration backoffDelay(
  int attempt, {
  Duration baseDelay = const Duration(seconds: 1),
  Duration maxDelay = const Duration(seconds: 30),
}) {
  // Se limita el exponente para que el desplazamiento no se desborde.
  final exponent = math.min(attempt - 1, 20);
  final milliseconds = baseDelay.inMilliseconds * (1 << exponent);
  return Duration(
    milliseconds: math.min(milliseconds, maxDelay.inMilliseconds),
  );
}

/// Indica si vale la pena reintentar tras este error.
///
/// Se reintentan los fallos transitorios (red, tiempo agotado, servidor). El
/// límite de peticiones (HTTP 429) no: reintentar solo gastaría más cuota.
bool isRetryable(Object error) {
  return error is Failure && error is! RateLimitFailure;
}

/// Ejecuta [task] y, si falla con un error reintentable, la repite con espera
/// exponencial hasta [maxAttempts] intentos en total.
///
/// Si se agotan los intentos, o el error no es reintentable, relanza el
/// último error.
Future<T> retryWithBackoff<T>(
  Future<T> Function() task, {
  int maxAttempts = 4,
  Duration baseDelay = const Duration(seconds: 1),
  Duration maxDelay = const Duration(seconds: 30),
  bool Function(Object error)? shouldRetry,
  void Function(int attempt, Duration delay, Object error)? onRetry,
  DelayFunction delay = Future.delayed,
}) async {
  assert(maxAttempts >= 1, 'maxAttempts debe ser al menos 1');
  final canRetry = shouldRetry ?? isRetryable;

  var attempt = 0;
  while (true) {
    attempt++;
    try {
      return await task();
    } catch (error) {
      if (attempt >= maxAttempts || !canRetry(error)) rethrow;

      final wait = backoffDelay(
        attempt,
        baseDelay: baseDelay,
        maxDelay: maxDelay,
      );
      onRetry?.call(attempt, wait, error);
      await delay(wait);
    }
  }
}

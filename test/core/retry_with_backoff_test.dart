import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/retry/retry_with_backoff.dart';

void main() {
  group('backoffDelay', () {
    test('duplica la espera en cada intento', () {
      expect(backoffDelay(1), const Duration(seconds: 1));
      expect(backoffDelay(2), const Duration(seconds: 2));
      expect(backoffDelay(3), const Duration(seconds: 4));
    });

    test('no pasa del máximo', () {
      expect(
        backoffDelay(10, maxDelay: const Duration(seconds: 5)),
        const Duration(seconds: 5),
      );
    });
  });

  group('retryWithBackoff', () {
    final waits = <Duration>[];
    setUp(waits.clear);

    // Registra la espera en lugar de esperar de verdad.
    Future<void> fakeDelay(Duration duration) async => waits.add(duration);

    test(
      'devuelve el resultado sin esperar si funciona a la primera',
      () async {
        var calls = 0;
        final result = await retryWithBackoff<String>(() async {
          calls++;
          return 'ok';
        }, delay: fakeDelay);

        expect(result, 'ok');
        expect(calls, 1);
        expect(waits, isEmpty);
      },
    );

    test('reintenta con espera creciente hasta que funciona', () async {
      var calls = 0;
      final result = await retryWithBackoff<String>(() async {
        calls++;
        if (calls < 3) throw const NetworkFailure();
        return 'ok';
      }, delay: fakeDelay);

      expect(result, 'ok');
      expect(calls, 3);
      expect(waits, [const Duration(seconds: 1), const Duration(seconds: 2)]);
    });

    test('se rinde al llegar al máximo de intentos', () async {
      var calls = 0;
      await expectLater(
        retryWithBackoff<void>(
          () async {
            calls++;
            throw const TimeoutFailure();
          },
          maxAttempts: 3,
          delay: fakeDelay,
        ),
        throwsA(isA<TimeoutFailure>()),
      );

      expect(calls, 3);
      expect(waits, [const Duration(seconds: 1), const Duration(seconds: 2)]);
    });

    test('no reintenta el límite de peticiones (429)', () async {
      var calls = 0;
      await expectLater(
        retryWithBackoff<void>(() async {
          calls++;
          throw const RateLimitFailure();
        }, delay: fakeDelay),
        throwsA(isA<RateLimitFailure>()),
      );

      expect(calls, 1);
      expect(waits, isEmpty);
    });

    test('no reintenta una consulta rechazada por GraphQL', () async {
      var calls = 0;
      await expectLater(
        retryWithBackoff<void>(() async {
          calls++;
          throw const GraphQLFailure();
        }, delay: fakeDelay),
        throwsA(isA<GraphQLFailure>()),
      );

      expect(calls, 1);
    });

    test('sí reintenta una respuesta parcial', () async {
      var calls = 0;
      await retryWithBackoff<void>(() async {
        calls++;
        if (calls < 2) throw const GraphQLFailure(partial: true);
      }, delay: fakeDelay);

      expect(calls, 2);
    });

    test('avisa cada reintento con onRetry', () async {
      final attempts = <int>[];
      var calls = 0;
      await retryWithBackoff<void>(
        () async {
          calls++;
          if (calls < 3) throw const ServerFailure();
        },
        delay: fakeDelay,
        onRetry: (attempt, delay, error) => attempts.add(attempt),
      );

      expect(attempts, [1, 2]);
    });
  });
}

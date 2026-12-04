import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/domain/entities/connectivity_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/presentation/widgets/connectivity_indicator.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';

import '../../helpers/fake_api_health_checker.dart';
import '../../helpers/fake_connectivity_repository.dart';
import '../../helpers/fake_pokemon_repository.dart';

void main() {
  late FakeConnectivityRepository connectivity;
  late FakeApiHealthChecker api;
  late FakePokemonRepository repository;

  setUp(() {
    connectivity = FakeConnectivityRepository();
    api = FakeApiHealthChecker();
    repository = FakePokemonRepository();
  });

  Future<void> pumpIndicator(WidgetTester tester) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityRepositoryProvider.overrideWithValue(connectivity),
          apiHealthCheckerProvider.overrideWithValue(api),
          pokemonRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(bottomNavigationBar: ConnectivityIndicator()),
        ),
      ),
    );
  }

  /// Vence el retraso anti-parpadeo (1 s) y reconstruye la pantalla.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  testWidgets('muestra «Comprobando conexión» antes de conocer la red', (
    tester,
  ) async {
    await pumpIndicator(tester);

    expect(find.text('Comprobando conexión…'), findsOneWidget);
  });

  testWidgets('online solo cuando la red y la API responden', (tester) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.text('En línea · actualizado'), findsOneWidget);
    expect(api.calls, 1);
  });

  testWidgets('nunca muestra «En línea» si la API no responde', (tester) async {
    api.reachable = false;
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.text('Servicio no disponible · datos locales'), findsOneWidget);
    expect(find.text('En línea · actualizado'), findsNothing);
  });

  testWidgets('offline cuando no hay red y no consulta la API', (tester) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.offline);
    await settle(tester);

    expect(find.text('Sin conexión · datos locales'), findsOneWidget);
    expect(api.calls, 0);
  });

  testWidgets('muestra «Sincronizando» mientras corre la descarga', (
    tester,
  ) async {
    repository.pendingSync = Completer<void>();
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.text('Sincronizando… puedes seguir navegando'), findsOneWidget);

    repository.pendingSync!.complete();
    await tester.pump();
    expect(find.text('En línea · actualizado'), findsOneWidget);
  });

  testWidgets('la etiqueta Semantics describe el estado', (tester) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.offline);
    await settle(tester);

    expect(
      find.bySemanticsLabel('Estado de conexión: Sin conexión · datos locales'),
      findsOneWidget,
    );
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/domain/entities/connectivity_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/presentation/widgets/connectivity_indicator.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/sync_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/sync_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/providers/catalog_sync_info_provider.dart';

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
          syncRepositoryProvider.overrideWithValue(
            SyncRepositoryImpl(connectivity: connectivity, healthChecker: api),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: const [ConnectivityIndicator()]),
          ),
        ),
      ),
    );
  }

  /// Vence el retraso anti-parpadeo (1 s) y reconstruye la pantalla.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  testWidgets('muestra indicador de carga antes de conocer la red', (
    tester,
  ) async {
    await pumpIndicator(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Verificando'), findsOneWidget);
  });

  testWidgets('online y actualizado muestra el icono wifi', (tester) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.byIcon(Icons.wifi), findsOneWidget);
    expect(find.text('En línea'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsNothing);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(api.calls, 1);
  });

  testWidgets('muestra alerta si la API no responde', (tester) async {
    api.reachable = false;
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.text('Sin servicio'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'^Estado de conexión: Servicio no disponible · datos locales\.',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('offline muestra wifi tachado y no consulta la API', (
    tester,
  ) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.offline);
    await settle(tester);

    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(api.calls, 0);
  });

  testWidgets('muestra circulito de carga mientras corre la descarga', (
    tester,
  ) async {
    repository.pendingSync = Completer<void>();
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sincronizando'), findsOneWidget);

    repository.pendingSync!.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('la etiqueta Semantics describe el estado', (tester) async {
    await pumpIndicator(tester);

    connectivity.emit(ConnectivityStatus.offline);
    await settle(tester);

    expect(
      find.bySemanticsLabel(
        RegExp(r'^Estado de conexión: Sin conexión · datos locales\.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('al tocar el icono muestra el detalle y última sincronización', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityRepositoryProvider.overrideWithValue(connectivity),
          apiHealthCheckerProvider.overrideWithValue(api),
          pokemonRepositoryProvider.overrideWithValue(repository),
          syncRepositoryProvider.overrideWithValue(
            SyncRepositoryImpl(connectivity: connectivity, healthChecker: api),
          ),
          catalogSyncInfoProvider.overrideWith(
            () => _FixedSyncInfoNotifier(
              CatalogSyncInfo(
                state: SyncState.waitingRetry,
                lastSuccessAt: DateTime(2026, 12, 5, 9, 15),
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: const [ConnectivityIndicator()]),
          ),
        ),
      ),
    );

    connectivity.emit(ConnectivityStatus.online);
    await settle(tester);

    await tester.tap(find.byType(ConnectivityIndicator));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Reintentando conexión… datos locales'), findsOneWidget);
    expect(find.text('Datos locales · última sync 09:15'), findsOneWidget);
  });
}

class _FixedSyncInfoNotifier extends CatalogSyncInfoNotifier {
  _FixedSyncInfoNotifier(this._info);

  final CatalogSyncInfo _info;

  @override
  CatalogSyncInfo build() => _info;
}

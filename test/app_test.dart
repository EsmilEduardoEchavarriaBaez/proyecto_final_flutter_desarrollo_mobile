import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/app/app.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/domain/entities/connectivity_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/sync_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'helpers/fake_api_health_checker.dart';
import 'helpers/fake_connectivity_repository.dart';
import 'helpers/fake_favorite_repository.dart';
import 'helpers/fake_pokemon_repository.dart';
import 'helpers/pokemon_test_data.dart';

void main() {
  testWidgets('la app abre el catálogo con el indicador de conectividad', (
    tester,
  ) async {
    final connectivity = FakeConnectivityRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(
            FakePokemonRepository(stored: [bulbasaur]),
          ),
          favoriteRepositoryProvider.overrideWithValue(
            FakeFavoriteRepository(),
          ),
          connectivityRepositoryProvider.overrideWithValue(connectivity),
          apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
          syncRepositoryProvider.overrideWithValue(
            SyncRepositoryImpl(
              connectivity: connectivity,
              healthChecker: FakeApiHealthChecker(),
            ),
          ),
        ],
        child: const PokedexApp(),
      ),
    );

    connectivity.emit(ConnectivityStatus.offline);
    // Vence el retraso anti-parpadeo del indicador (1 s).
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Pokédex'), findsOneWidget);
    expect(find.text('Bulbasaur'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsWidgets);
    expect(find.byIcon(Icons.settings), findsWidgets);
  });

  testWidgets(
    'abrir detalle de un favorito en MainShell no duplica Hero tags (PA-06)',
    (tester) async {
      final connectivity = FakeConnectivityRepository();
      final favorites = FakeFavoriteRepository();
      await favorites.toggle(bulbasaur.id);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pokemonRepositoryProvider.overrideWithValue(
              FakePokemonRepository(stored: [bulbasaur]),
            ),
            favoriteRepositoryProvider.overrideWithValue(favorites),
            connectivityRepositoryProvider.overrideWithValue(connectivity),
            apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
            syncRepositoryProvider.overrideWithValue(
              SyncRepositoryImpl(
                connectivity: connectivity,
                healthChecker: FakeApiHealthChecker(),
              ),
            ),
          ],
          child: const PokedexApp(),
        ),
      );

      connectivity.emit(ConnectivityStatus.offline);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      await tester.tap(find.text('Bulbasaur').first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('#0001'), findsOneWidget);
    },
  );

  testWidgets(
    'reconectar desde offline dispara sincronización automática (PA-07)',
    (tester) async {
      final connectivity = FakeConnectivityRepository();
      final repository = FakePokemonRepository(stored: [bulbasaur]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pokemonRepositoryProvider.overrideWithValue(repository),
            favoriteRepositoryProvider.overrideWithValue(
              FakeFavoriteRepository(),
            ),
            connectivityRepositoryProvider.overrideWithValue(connectivity),
            apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
            syncRepositoryProvider.overrideWithValue(
              SyncRepositoryImpl(
                connectivity: connectivity,
                healthChecker: FakeApiHealthChecker(),
              ),
            ),
          ],
          child: const PokedexApp(),
        ),
      );

      // Primero entra en offline.
      connectivity.emit(ConnectivityStatus.offline);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      final callsWhileOffline = repository.syncCalls.length;

      // Restablece red sin tocar la UI (offline → verifying → online).
      connectivity.emit(ConnectivityStatus.online);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(repository.syncCalls.length, greaterThan(callsWhileOffline));
      expect(repository.syncCalls.last, isTrue);
    },
  );
}

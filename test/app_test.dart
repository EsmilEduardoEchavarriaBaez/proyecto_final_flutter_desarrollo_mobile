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
}

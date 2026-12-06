import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/favorites_page.dart';

import '../../../helpers/fake_api_health_checker.dart';
import '../../../helpers/fake_connectivity_repository.dart';
import '../../../helpers/fake_favorite_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/fake_sync_repository.dart';
import '../../../helpers/pokemon_test_data.dart';

void main() {
  testWidgets('sin favoritos muestra el estado vacío', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
          favoriteRepositoryProvider.overrideWithValue(
            FakeFavoriteRepository(),
          ),
          connectivityRepositoryProvider.overrideWithValue(
            FakeConnectivityRepository(),
          ),
          apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
          syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        ],
        child: const MaterialApp(home: FavoritesPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Aún no tienes favoritos'), findsOneWidget);
  });

  testWidgets('muestra los favoritos guardados', (tester) async {
    final repository = FakeFavoriteRepository(catalog: [bulbasaur]);
    await repository.toggle(bulbasaur.id);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
          favoriteRepositoryProvider.overrideWithValue(repository),
          connectivityRepositoryProvider.overrideWithValue(
            FakeConnectivityRepository(),
          ),
          apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
          syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        ],
        child: const MaterialApp(home: FavoritesPage()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Bulbasaur'), findsOneWidget);
  });
}

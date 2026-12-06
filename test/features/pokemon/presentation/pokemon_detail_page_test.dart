import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/pokemon_detail_page.dart';

import '../../../helpers/fake_favorite_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/pokemon_test_data.dart';

void main() {
  final detail = PokemonDetail(
    pokemon: bulbasaur,
    heightM: 0.7,
    weightKg: 6.9,
    eggGroups: const ['monster', 'plant'],
    stats: const [
      PokemonStat(name: 'hp', baseValue: 45),
      PokemonStat(name: 'speed', baseValue: 45),
    ],
    abilities: const [
      PokemonAbility(name: 'overgrow', isHidden: false),
      PokemonAbility(name: 'chlorophyll', isHidden: true),
    ],
    evolutions: const [],
    moves: const [],
    forms: const [],
    typeMatchups: const {'fire': 2, 'water': 0.5},
  );

  testWidgets('muestra estadísticas, habilidades y «No evoluciona»', (
    tester,
  ) async {
    final repository = FakePokemonRepository()..setDetail(detail);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(repository),
          favoriteRepositoryProvider.overrideWithValue(
            FakeFavoriteRepository(),
          ),
        ],
        child: MaterialApp(home: PokemonDetailPage(pokemon: bulbasaur)),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pokemonRepositoryProvider.overrideWithValue(repository),
          favoriteRepositoryProvider.overrideWithValue(
            FakeFavoriteRepository(),
          ),
        ],
        child: MaterialApp(home: PokemonDetailPage(pokemon: bulbasaur)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Total: 90'), findsOneWidget);
    expect(find.text('Overgrow'), findsOneWidget);
    expect(find.text('Oculta'), findsOneWidget);
    expect(find.text('No evoluciona'), findsOneWidget);

    expect(find.text('Total: 90'), findsOneWidget);
    expect(find.text('Overgrow'), findsOneWidget);
    expect(find.text('Oculta'), findsOneWidget);
    expect(find.text('No evoluciona'), findsOneWidget);
  });
}

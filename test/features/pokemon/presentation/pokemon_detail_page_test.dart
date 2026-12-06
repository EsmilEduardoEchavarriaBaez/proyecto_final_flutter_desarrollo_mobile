import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/pokemon_detail_page.dart';

import '../../../helpers/fake_favorite_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/pokemon_test_data.dart';

void main() {
  Widget buildPage(FakePokemonRepository repository, Pokemon pokemon) {
    return ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWithValue(repository),
        favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository()),
      ],
      child: MaterialApp(home: PokemonDetailPage(pokemon: pokemon)),
    );
  }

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

    await tester.pumpWidget(buildPage(repository, bulbasaur));
    await tester.pump();
    await tester.pump();

    expect(find.text('Total: 90'), findsOneWidget);
    expect(find.text('Overgrow'), findsOneWidget);
    expect(find.text('Oculta'), findsOneWidget);
    expect(find.text('No evoluciona'), findsOneWidget);
  });

  testWidgets('muestra evoluciones con nombres y objeto', (tester) async {
    const eevee = Pokemon(
      id: 133,
      dexNumber: 133,
      name: 'eevee',
      types: ['normal'],
    );
    final eeveeDetail = PokemonDetail(
      pokemon: eevee,
      heightM: 0.3,
      weightKg: 6.5,
      eggGroups: const ['ground'],
      stats: const [PokemonStat(name: 'hp', baseValue: 55)],
      abilities: const [],
      evolutions: const [
        PokemonEvolution(
          fromId: 133,
          toId: 136,
          fromName: 'eevee',
          toName: 'flareon',
          trigger: 'use-item',
          item: 'fire-stone',
        ),
      ],
      moves: const [],
      forms: const [],
      typeMatchups: const {},
    );
    final repository = FakePokemonRepository()..setDetail(eeveeDetail);

    await tester.pumpWidget(buildPage(repository, eevee));
    await tester.pump();
    await tester.pump();

    expect(find.text('Eevee → Flareon'), findsOneWidget);
    expect(find.text('Objeto: Fire Stone'), findsOneWidget);
  });

  testWidgets('permite alternar shiny y cambiar de forma', (tester) async {
    const charizard = Pokemon(
      id: 6,
      dexNumber: 6,
      name: 'charizard',
      types: ['fire', 'flying'],
    );
    final charizardDetail = PokemonDetail(
      pokemon: charizard,
      heightM: 1.7,
      weightKg: 90.5,
      eggGroups: const ['monster', 'dragon'],
      stats: const [PokemonStat(name: 'hp', baseValue: 78)],
      abilities: const [],
      evolutions: const [],
      moves: const [],
      shinyImageUrl: 'https://example.com/charizard-shiny.png',
      forms: const [
        PokemonForm(
          name: 'charizard',
          types: ['fire', 'flying'],
          isDefault: true,
          shinyImageUrl: 'https://example.com/charizard-shiny.png',
        ),
        PokemonForm(
          name: 'charizard-mega-x',
          types: ['fire', 'dragon'],
          shinyImageUrl: 'https://example.com/charizard-mega-x-shiny.png',
        ),
      ],
      typeMatchups: const {},
    );
    final repository = FakePokemonRepository()..setDetail(charizardDetail);

    await tester.pumpWidget(buildPage(repository, charizard));
    await tester.pump();
    await tester.pump();

    expect(find.text('Ver shiny'), findsOneWidget);
    await tester.tap(find.text('Ver shiny'));
    await tester.pump();
    expect(find.text('Shiny'), findsOneWidget);

    expect(find.text('Formas'), findsOneWidget);
    expect(find.text('Volador'), findsOneWidget);
    await tester.tap(find.text('Charizard Mega X'));
    await tester.pump();
    expect(find.text('Dragón'), findsOneWidget);
  });

  testWidgets('muestra el mensaje del Failure y permite reintentar', (
    tester,
  ) async {
    final repository = FakePokemonRepository()
      ..detailError = const NetworkFailure();

    await tester.pumpWidget(buildPage(repository, bulbasaur));
    await tester.pump();
    await tester.pump();

    expect(find.text('No hay conexión a internet.'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    repository
      ..detailError = null
      ..setDetail(detail);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump();

    expect(repository.detailCalls, 2);
    expect(find.text('Total: 90'), findsOneWidget);
  });

  testWidgets('filtra y ordena movimientos por método y nombre', (
    tester,
  ) async {
    final detailWithMoves = PokemonDetail(
      pokemon: bulbasaur,
      heightM: 0.7,
      weightKg: 6.9,
      eggGroups: const ['monster'],
      stats: const [PokemonStat(name: 'hp', baseValue: 45)],
      abilities: const [],
      evolutions: const [],
      forms: const [],
      typeMatchups: const {},
      moves: const [
        PokemonMove(
          name: 'tackle',
          versionGroup: 'red-blue',
          learnMethod: 'level-up',
          levelLearned: 1,
        ),
        PokemonMove(
          name: 'vine-whip',
          versionGroup: 'scarlet-violet',
          learnMethod: 'level-up',
          levelLearned: 7,
        ),
        PokemonMove(
          name: 'solar-beam',
          versionGroup: 'scarlet-violet',
          learnMethod: 'machine',
        ),
      ],
    );
    final repository = FakePokemonRepository()..setDetail(detailWithMoves);

    await tester.pumpWidget(buildPage(repository, bulbasaur));
    await tester.pump();
    await tester.pump();

    final outerScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Movimientos (2)'),
      300,
      scrollable: outerScroll,
    );
    expect(find.text('Vine Whip'), findsOneWidget);
    expect(find.text('Solar Beam'), findsOneWidget);
    expect(find.text('Tackle'), findsNothing);

    final tmChip = find.widgetWithText(ChoiceChip, 'MT/MO');
    await tester.ensureVisible(tmChip);
    await tester.pump();
    await tester.tap(tmChip);
    await tester.pump();

    expect(find.text('Solar Beam'), findsOneWidget);
    expect(find.text('Vine Whip'), findsNothing);
  });
}

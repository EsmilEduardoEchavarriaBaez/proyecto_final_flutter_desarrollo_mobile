import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/share/pokemon_card_sharer.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/pokemon_detail_page.dart';

import '../../../helpers/fake_favorite_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/fake_sync_repository.dart';
import '../../../helpers/pokemon_test_data.dart';

class _FakePokemonCardSharer implements PokemonCardSharer {
  final Completer<void> shared = Completer<void>();
  Uint8List? lastBytes;
  String? lastFileName;
  String? lastText;

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
    required String text,
  }) async {
    lastBytes = bytes;
    lastFileName = fileName;
    lastText = text;
    if (!shared.isCompleted) shared.complete();
  }
}

void main() {
  Widget buildPage(
    FakePokemonRepository repository,
    Pokemon pokemon, {
    PokemonCardSharer? sharer,
  }) {
    return ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWithValue(repository),
        favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository()),
        syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        if (sharer != null) pokemonCardSharerProvider.overrideWithValue(sharer),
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
      find.text('Movimientos (1)'),
      300,
      scrollable: outerScroll,
    );
    // Por defecto (RF-DET-05): solo la versión más reciente y método level-up.
    expect(find.text('Vine Whip'), findsOneWidget);
    expect(find.text('Solar Beam'), findsNothing);
    expect(find.text('Tackle'), findsNothing);

    final tmChip = find.widgetWithText(ChoiceChip, 'MT/MO');
    await tester.ensureVisible(tmChip);
    await tester.pump();
    await tester.tap(tmChip);
    await tester.pump();

    expect(find.text('Solar Beam'), findsOneWidget);
    expect(find.text('Vine Whip'), findsNothing);

    final allChip = find.widgetWithText(ChoiceChip, 'Todos');
    await tester.ensureVisible(allChip);
    await tester.pump();
    await tester.tap(allChip);
    await tester.pump();

    expect(find.text('Movimientos (2)'), findsOneWidget);
    expect(find.text('Vine Whip'), findsOneWidget);
    expect(find.text('Solar Beam'), findsOneWidget);
  });

  testWidgets('abre la tarjeta infográfica y exporta a PNG', (tester) async {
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
      stats: const [
        PokemonStat(name: 'hp', baseValue: 78),
        PokemonStat(name: 'attack', baseValue: 84),
        PokemonStat(name: 'defense', baseValue: 78),
        PokemonStat(name: 'special-attack', baseValue: 109),
        PokemonStat(name: 'special-defense', baseValue: 85),
        PokemonStat(name: 'speed', baseValue: 100),
      ],
      abilities: const [
        PokemonAbility(name: 'blaze', isHidden: false),
        PokemonAbility(name: 'solar-power', isHidden: true),
      ],
      evolutions: const [],
      moves: const [],
      forms: const [],
      typeMatchups: const {'rock': 4, 'water': 2, 'electric': 2},
    );
    final repository = FakePokemonRepository()..setDetail(charizardDetail);
    final sharer = _FakePokemonCardSharer();

    await tester.pumpWidget(buildPage(repository, charizard, sharer: sharer));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Exportar a PNG'));
    await tester.pumpAndSettle();

    expect(find.text('Exportar a PNG'), findsOneWidget);
    expect(find.text('Ficha táctica compacta'), findsOneWidget);
    expect(find.text('×4 Roca'), findsOneWidget);
    expect(find.text('×2 Agua'), findsOneWidget);
    expect(find.text('Pokédex Offline-First'), findsOneWidget);

    await tester.tap(find.text('Compartir PNG'));
    for (var i = 0; i < 60 && !sharer.shared.isCompleted; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }

    expect(sharer.lastFileName, 'charizard.png');
    expect(sharer.lastBytes, isNotNull);
    expect(sharer.lastBytes!.isNotEmpty, isTrue);
  });

  testWidgets(
    'el AppBar y cabecera toman el color del tipo principal del Pokémon',
    (tester) async {
      final repository = FakePokemonRepository()..setDetail(detail);

      await tester.pumpWidget(buildPage(repository, bulbasaur));
      await tester.pump();
      await tester.pump();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, isNotNull);
    },
  );

  testWidgets('cambiar de variante actualiza los movimientos (RF-DET-08)', (
    tester,
  ) async {
    const vulpix = Pokemon(
      id: 37,
      dexNumber: 37,
      name: 'vulpix',
      types: ['fire'],
    );
    final vulpixDetail = PokemonDetail(
      pokemon: vulpix,
      heightM: 0.6,
      weightKg: 9.9,
      eggGroups: const ['ground'],
      stats: const [PokemonStat(name: 'hp', baseValue: 38)],
      abilities: const [],
      evolutions: const [],
      typeMatchups: const {},
      moves: const [
        PokemonMove(
          name: 'tackle',
          versionGroup: 'red-blue',
          learnMethod: 'level-up',
          levelLearned: 1,
        ),
        PokemonMove(
          name: 'ember',
          versionGroup: 'scarlet-violet',
          learnMethod: 'level-up',
          levelLearned: 1,
        ),
      ],
      forms: const [
        PokemonForm(name: 'vulpix', types: ['fire'], isDefault: true),
        PokemonForm(
          name: 'vulpix-alola',
          types: ['ice'],
          moves: [
            PokemonMove(
              name: 'ice-shard',
              versionGroup: 'sun-moon',
              learnMethod: 'level-up',
              levelLearned: 1,
            ),
            PokemonMove(
              name: 'powder-snow',
              versionGroup: 'ultra-sun-ultra-moon',
              learnMethod: 'level-up',
              levelLearned: 1,
            ),
          ],
        ),
      ],
    );
    final repository = FakePokemonRepository()..setDetail(vulpixDetail);

    await tester.pumpWidget(buildPage(repository, vulpix));
    await tester.pump();
    await tester.pump();

    final outerScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Ember'),
      300,
      scrollable: outerScroll,
    );
    expect(find.text('Ember'), findsOneWidget);
    expect(find.text('Powder Snow'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Vulpix Alola'),
      -300,
      scrollable: outerScroll,
    );
    await tester.tap(find.text('Vulpix Alola'));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Powder Snow'),
      300,
      scrollable: outerScroll,
    );
    expect(find.text('Powder Snow'), findsOneWidget);
    expect(find.text('Ember'), findsNothing);
  });

  testWidgets('detalle soporta texto al 200 % sin desbordarse (RNF-ACC-04)', (
    tester,
  ) async {
    final repository = FakePokemonRepository()..setDetail(detail);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: buildPage(repository, bulbasaur),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Total: 90'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/mappers/pokemon_detail_mapper.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_detail_dto.dart';

import '../../../helpers/pokeapi_fixtures.dart';

void main() {
  group('toUpsert con la respuesta real de Charizard', () {
    final upsert = PokemonDetailMapper.toUpsert(detailFixture('charizard'));

    test('actualiza la fila del catálogo con altura, peso y total', () {
      final pokemon = upsert.pokemon.pokemon;
      expect(pokemon.id.value, 6);
      expect(pokemon.heightDm.value, 17);
      expect(pokemon.weightHg.value, 905);
      expect(pokemon.baseTotal.value, 534);
      expect(upsert.pokemon.types.map((t) => t.name), ['fire', 'flying']);
    });

    test('guarda las seis estadísticas y las habilidades con su efecto', () {
      expect(upsert.stats, hasLength(6));
      expect(upsert.pokemonAbilities.map((a) => a.isHidden.value), [
        false,
        true,
      ]);
      // El efecto en español tiene prioridad sobre el resumen en inglés.
      expect(upsert.abilities.first.effectSummary.value, contains('Fuego'));
    });

    test('no repite un movimiento del mismo version group y método', () {
      final ember = upsert.pokemonMoves.where(
        (m) =>
            m.versionGroup.value == 'red-blue' &&
            m.learnMethod.value == 'level-up',
      );
      // PokeAPI lo envía dos veces (niveles 1 y 9): queda el de menor nivel.
      expect(ember, hasLength(1));
      expect(ember.single.levelLearned.value, 1);
    });

    test('el nivel solo se guarda para los movimientos por nivel', () {
      final machine = upsert.pokemonMoves.firstWhere(
        (m) => m.learnMethod.value == 'machine',
      );
      expect(machine.levelLearned.value, isNull);
    });

    test('arma la cadena evolutiva con su disparador principal', () {
      expect(upsert.evolutionChainIds, [4, 5, 6]);
      expect(
        [
          for (final e in upsert.evolutions)
            (e.fromPokemonId.value, e.toPokemonId.value, e.minLevel.value),
        ],
        [(4, 5, 16), (5, 6, 36)],
      );
    });

    test('guarda las variantes con sus tipos e imagen shiny', () {
      final megaX = upsert.forms.firstWhere(
        (f) => f.form.name.value == 'charizard-mega-x',
      );
      expect(megaX.form.id.value, 10034);
      expect(megaX.form.isDefault.value, isFalse);
      expect(megaX.types.map((t) => t.name), ['fire', 'dragon']);
      expect(megaX.form.shinyImageUrl.value, endsWith('shiny/10034.png'));
      expect(upsert.forms.where((f) => f.form.isDefault.value), hasLength(1));
    });

    test('guarda los grupos huevo', () {
      expect(upsert.eggGroups.map((g) => g.name.value), ['monster', 'dragon']);
    });
  });

  group('mainEvolutionMethod con las ramas de Eevee', () {
    final chain = detailFixture('eevee').evolutionChain;

    ({String trigger, int? minLevel, String? item}) methodOf(String name) {
      final species = chain.firstWhere((s) => s.name == name);
      return PokemonDetailMapper.mainEvolutionMethod(species.methods);
    }

    test('piedra para Vaporeon', () {
      final method = methodOf('vaporeon');
      expect(method.trigger, 'use-item');
      expect(method.item, 'water-stone');
    });

    test('amistad para Espeon (también depende de la hora)', () {
      expect(methodOf('espeon').trigger, 'happiness');
    });

    test('Leafeon tiene ocho formas según el juego: gana la piedra', () {
      final method = methodOf('leafeon');
      expect(method.trigger, 'use-item');
      expect(method.item, 'leaf-stone');
    });

    test('un nivel concreto tiene prioridad', () {
      final method = PokemonDetailMapper.mainEvolutionMethod(const [
        EvolutionMethodDto(trigger: 'use-item', item: 'moon-stone'),
        EvolutionMethodDto(trigger: 'level-up', minLevel: 22),
      ]);
      expect(method.trigger, 'level-up');
      expect(method.minLevel, 22);
    });

    test('la hora del día sin amistad cuenta como time-of-day', () {
      final method = PokemonDetailMapper.mainEvolutionMethod(const [
        EvolutionMethodDto(trigger: 'level-up', timeOfDay: 'night'),
      ]);
      expect(method.trigger, 'time-of-day');
    });
  });

  group('summarizeEffect (RF-DET-03)', () {
    test('une los saltos de línea que trae PokeAPI', () {
      expect(
        PokemonDetailMapper.summarizeEffect(spanish: 'Potencia sus\nataques.'),
        'Potencia sus ataques.',
      );
    });

    test('usa el resumen en inglés si no hay texto en español', () {
      expect(
        PokemonDetailMapper.summarizeEffect(english: 'Raises Speed.'),
        'Raises Speed.',
      );
    });

    test('recorta a 160 caracteres sin partir palabras', () {
      final long = List.filled(60, 'palabra').join(' ');

      final summary = PokemonDetailMapper.summarizeEffect(spanish: long)!;

      expect(summary.length, lessThanOrEqualTo(160));
      expect(summary, endsWith('palabra…'));
    });

    test('sin texto devuelve null', () {
      expect(PokemonDetailMapper.summarizeEffect(spanish: '  '), isNull);
    });
  });

  test('combineMatchups multiplica los factores contra cada tipo', () {
    final matchups = PokemonDetailMapper.combineMatchups(const [
      (attackingType: 'rock', defendingTypeId: 10, multiplier: 2),
      (attackingType: 'rock', defendingTypeId: 3, multiplier: 2),
      (attackingType: 'ground', defendingTypeId: 10, multiplier: 2),
      (attackingType: 'ground', defendingTypeId: 3, multiplier: 0),
    ]);

    expect(matchups, {'rock': 4.0, 'ground': 0.0});
  });
}

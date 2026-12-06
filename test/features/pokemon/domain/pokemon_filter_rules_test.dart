import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/filter/pokemon_filter_rules.dart';

void main() {
  final pokemon = [
    const Pokemon(
      id: 1,
      dexNumber: 1,
      name: 'bulbasaur',
      types: ['grass', 'poison'],
    ),
    const Pokemon(id: 4, dexNumber: 4, name: 'charmander', types: ['fire']),
    const Pokemon(id: 152, dexNumber: 152, name: 'chikorita', types: ['grass']),
    const Pokemon(id: 7, dexNumber: 7, name: 'squirtle', types: ['water']),
  ];

  group('generationOf', () {
    test('asigna la generación según la Pokédex nacional', () {
      expect(generationOf(1), 1);
      expect(generationOf(151), 1);
      expect(generationOf(152), 2);
      expect(generationOf(1025), 9);
      expect(generationOf(1500), 9);
    });
  });

  group('applyFilter', () {
    test('sin filtros devuelve todo ordenado por número', () {
      final result = applyFilter(pokemon, const PokemonFilter());
      expect(result.map((p) => p.name), [
        'bulbasaur',
        'charmander',
        'squirtle',
        'chikorita',
      ]);
    });

    test('filtra por tipo', () {
      final result = applyFilter(
        pokemon,
        const PokemonFilter(types: {'grass'}),
      );
      expect(result.map((p) => p.name), ['bulbasaur', 'chikorita']);
    });

    test('filtra por generación', () {
      final result = applyFilter(
        pokemon,
        const PokemonFilter(generations: {2}),
      );
      expect(result.map((p) => p.name), ['chikorita']);
    });

    test('combina texto y tipo', () {
      final result = applyFilter(
        pokemon,
        const PokemonFilter(nameQuery: 'char', types: {'fire'}),
      );
      expect(result.map((p) => p.name), ['charmander']);
    });

    test('ordena por nombre', () {
      final result = applyFilter(
        pokemon,
        const PokemonFilter(sort: PokemonSort.name),
      );
      expect(result.map((p) => p.name), [
        'bulbasaur',
        'charmander',
        'chikorita',
        'squirtle',
      ]);
    });

    test('ordena por total base de mayor a menor y desempata por número', () {
      final withStats = [
        const Pokemon(
          id: 1,
          dexNumber: 1,
          name: 'bulbasaur',
          types: ['grass', 'poison'],
          baseTotal: 318,
        ),
        const Pokemon(
          id: 6,
          dexNumber: 6,
          name: 'charizard',
          types: ['fire', 'flying'],
          baseTotal: 534,
        ),
        const Pokemon(
          id: 152,
          dexNumber: 152,
          name: 'chikorita',
          types: ['grass'],
          baseTotal: 318,
        ),
        const Pokemon(
          id: 155,
          dexNumber: 155,
          name: 'cyndaquil',
          types: ['fire'],
          baseTotal: 309,
        ),
      ];

      final result = applyFilter(
        withStats,
        const PokemonFilter(sort: PokemonSort.baseTotal),
      );
      expect(result.map((p) => p.name), [
        'charizard',
        'bulbasaur',
        'chikorita',
        'cyndaquil',
      ]);
    });
  });

  group('activeFilterCount', () {
    test('cuenta tipos, generaciones y orden distinto de número', () {
      expect(activeFilterCount(const PokemonFilter()), 0);
      expect(
        activeFilterCount(
          const PokemonFilter(types: {'fire', 'water'}, generations: {1}),
        ),
        3,
      );
      expect(activeFilterCount(const PokemonFilter(sort: PokemonSort.name)), 1);
    });

    test('no cuenta el texto de búsqueda', () {
      expect(activeFilterCount(const PokemonFilter(nameQuery: 'pika')), 0);
    });
  });
}

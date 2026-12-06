import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_upsert.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';

/// Filtros y orden del catálogo resueltos en SQL (RF-FIL-01, RF-FIL-03,
/// RNF-REN-02).
void main() {
  late AppDatabase db;
  late PokemonLocalDataSource dataSource;

  const grass = (id: 12, name: 'grass');
  const poison = (id: 4, name: 'poison');
  const fire = (id: 10, name: 'fire');
  const flying = (id: 3, name: 'flying');
  const electric = (id: 13, name: 'electric');

  PokemonUpsert pokemon(
    int id,
    String name,
    List<({int id, String name})> types, {
    required int generation,
    required int baseTotal,
  }) {
    return PokemonUpsert(
      pokemon: PokemonTableCompanion.insert(
        id: Value(id),
        dexNumber: id,
        name: name,
        generation: generation,
        baseTotal: Value(baseTotal),
      ),
      types: types,
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dataSource = PokemonLocalDataSource(db);
    await dataSource.upsertAll([
      pokemon(1, 'bulbasaur', [grass, poison], generation: 1, baseTotal: 318),
      pokemon(6, 'charizard', [fire, flying], generation: 1, baseTotal: 534),
      pokemon(25, 'pikachu', [electric], generation: 1, baseTotal: 320),
      pokemon(152, 'chikorita', [grass], generation: 2, baseTotal: 318),
      pokemon(155, 'cyndaquil', [fire], generation: 2, baseTotal: 309),
    ]);
  });

  tearDown(() => db.close());

  Future<List<String>> names(PokemonFilter filter) async {
    final rows = await dataSource.watchAll(filter: filter).first;
    return [for (final item in rows) item.row.name];
  }

  test('sin filtro devuelve todo, por número', () async {
    expect(await names(const PokemonFilter()), [
      'bulbasaur',
      'charizard',
      'pikachu',
      'chikorita',
      'cyndaquil',
    ]);
  });

  test('busca por parte del nombre sin importar mayúsculas', () async {
    expect(await names(const PokemonFilter(nameQuery: 'CHI')), ['chikorita']);
  });

  test('los comodines de LIKE se buscan como texto', () async {
    expect(await names(const PokemonFilter(nameQuery: '%')), isEmpty);
    expect(await names(const PokemonFilter(nameQuery: '_')), isEmpty);
  });

  test('filtra por tipo: basta con tener uno de los elegidos', () async {
    expect(await names(const PokemonFilter(types: {'fire'})), [
      'charizard',
      'cyndaquil',
    ]);
    expect(await names(const PokemonFilter(types: {'poison', 'electric'})), [
      'bulbasaur',
      'pikachu',
    ]);
  });

  test('el filtro por tipo conserva todos los tipos del Pokémon', () async {
    final rows = await dataSource
        .watchAll(filter: const PokemonFilter(types: {'flying'}))
        .first;
    expect(rows.single.types, ['fire', 'flying']);
  });

  test('filtra por generación', () async {
    expect(await names(const PokemonFilter(generations: {2})), [
      'chikorita',
      'cyndaquil',
    ]);
  });

  test('combina búsqueda, tipo y generación', () async {
    expect(
      await names(
        const PokemonFilter(nameQuery: 'c', types: {'fire'}, generations: {2}),
      ),
      ['cyndaquil'],
    );
  });

  test('ordena por nombre', () async {
    expect(await names(const PokemonFilter(sort: PokemonSort.name)), [
      'bulbasaur',
      'charizard',
      'chikorita',
      'cyndaquil',
      'pikachu',
    ]);
  });

  test('ordena por total base, de mayor a menor y luego por número', () async {
    expect(await names(const PokemonFilter(sort: PokemonSort.baseTotal)), [
      'charizard',
      'pikachu',
      'bulbasaur',
      'chikorita',
      'cyndaquil',
    ]);
  });

  test('el stream vuelve a emitir cuando llega una página nueva', () async {
    final emissions = <int>[];
    final subscription = dataSource
        .watchAll(filter: const PokemonFilter(types: {'grass'}))
        .listen((rows) => emissions.add(rows.length));

    await pumpEventQueue();
    await dataSource.upsertAll([
      pokemon(253, 'grovyle', [grass], generation: 3, baseTotal: 405),
    ]);
    await pumpEventQueue();
    await subscription.cancel();

    expect(emissions, [2, 3]);
  });
}

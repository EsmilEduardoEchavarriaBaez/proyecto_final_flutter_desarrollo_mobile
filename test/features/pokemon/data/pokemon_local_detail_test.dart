import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/mappers/pokemon_detail_mapper.dart';

import '../../../helpers/pokeapi_fixtures.dart';

/// Guardado del detalle en la base local (RNF-RES-04, PA-13, OF-21).
void main() {
  late AppDatabase db;
  late PokemonLocalDataSource local;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    local = PokemonLocalDataSource(db);
    final chart = PokemonDetailMapper.typeChartToRows(typeChartFixture());
    await local.saveTypeChart(types: chart.types, matchups: chart.matchups);
  });

  tearDown(() => db.close());

  Future<int> count(TableInfo<Table, Object?> table) async {
    final amount = countAll();
    final query = db.selectOnly(table)..addColumns([amount]);
    return query.map((row) => row.read(amount)!).getSingle();
  }

  test('sin detalle guardado, readDetail devuelve null', () async {
    expect(await local.readDetail(6), isNull);
  });

  test('guardar el mismo detalle tres veces no duplica filas', () async {
    final upsert = PokemonDetailMapper.toUpsert(detailFixture('charizard'));
    final tables = <TableInfo<Table, Object?>>[
      db.pokemonTable,
      db.pokemonTypeTable,
      db.statTable,
      db.abilityTable,
      db.pokemonAbilityTable,
      db.moveTable,
      db.pokemonMoveTable,
      db.eggGroupTable,
      db.pokemonEggGroupTable,
      db.formTable,
      db.formTypeTable,
    ];

    await local.saveDetail(upsert);
    final before = [for (final table in tables) await count(table)];
    await local.saveDetail(upsert);
    await local.saveDetail(upsert);
    final after = [for (final table in tables) await count(table)];

    expect(after, before);
    expect(before, everyElement(greaterThan(0)));
  });

  test('guardar un detalle no toca los favoritos (OF-21)', () async {
    await db
        .into(db.favoriteTable)
        .insert(FavoriteTableCompanion.insert(pokemonId: const Value(6)));

    await local.saveDetail(
      PokemonDetailMapper.toUpsert(detailFixture('charizard')),
    );

    expect(await count(db.favoriteTable), 1);
  });

  test('las formas se reemplazan junto con sus tipos', () async {
    final upsert = PokemonDetailMapper.toUpsert(detailFixture('charizard'));
    await local.saveDetail(upsert);
    await local.saveDetail(upsert);

    // Charizard tiene 4 formas (normal, mega X, mega Y y gigamax), todas con
    // dos tipos: 8 filas de tipos, ni una más tras volver a guardar.
    expect(await count(db.formTable), 4);
    expect(await count(db.formTypeTable), 8);
  });

  test('watchDetail emite null y luego el detalle al guardarlo', () async {
    final emissions = <String?>[];
    final subscription = local
        .watchDetail(6)
        .listen((record) => emissions.add(record?.pokemon.row.name));

    await pumpEventQueue();
    await local.saveDetail(
      PokemonDetailMapper.toUpsert(detailFixture('charizard')),
    );
    await pumpEventQueue();
    await subscription.cancel();

    expect(emissions.first, isNull);
    expect(emissions.last, 'charizard');
  });
}

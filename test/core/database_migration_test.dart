import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';

/// Migraciones del esquema Drift (PS-10): v2 → v4 y v3 → v4 sin perder datos.
void main() {
  test('v2 → v4 agrega columnas y form_move_table conservando datos', () async {
    final directory = await Directory.systemTemp.createTemp('pokedex_v2');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/pokedex.sqlite');

    // Se crea una base v2: sin columnas de v3 ni `form_move_table` de v4.
    final v2 = AppDatabase(NativeDatabase(file));
    await v2
        .into(v2.pokemonTable)
        .insert(
          PokemonTableCompanion.insert(
            id: const Value(6),
            dexNumber: 6,
            name: 'charizard',
            generation: 1,
          ),
        );
    await v2
        .into(v2.formTable)
        .insert(
          FormTableCompanion.insert(
            id: const Value(10034),
            pokemonId: 6,
            name: 'charizard-mega-x',
          ),
        );
    await v2.customStatement('DROP TABLE form_move_table');
    await v2.customStatement(
      'ALTER TABLE form_table DROP COLUMN shiny_image_url',
    );
    await v2.customStatement('ALTER TABLE evolution_table DROP COLUMN item');
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    // Al abrirla con la app actual se ejecuta onUpgrade(2 → 4).
    final v4 = AppDatabase(NativeDatabase(file));
    addTearDown(v4.close);

    Future<List<String>> columnsOf(String table) async {
      final rows = await v4.customSelect('PRAGMA table_info($table)').get();
      return [for (final row in rows) row.read<String>('name')];
    }

    expect(await columnsOf('form_table'), contains('shiny_image_url'));
    expect(await columnsOf('evolution_table'), contains('item'));
    expect(await columnsOf('form_move_table'), contains('form_id'));

    final form = await v4.select(v4.formTable).getSingle();
    expect(form.name, 'charizard-mega-x');
    expect(form.shinyImageUrl, isNull);

    final version = await v4.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 4);
  });

  test('v3 → v4 crea form_move_table sin perder datos previos', () async {
    final directory = await Directory.systemTemp.createTemp('pokedex_v3');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/pokedex.sqlite');

    final v3 = AppDatabase(NativeDatabase(file));
    await v3
        .into(v3.pokemonTable)
        .insert(
          PokemonTableCompanion.insert(
            id: const Value(37),
            dexNumber: 37,
            name: 'vulpix',
            generation: 1,
          ),
        );
    await v3
        .into(v3.formTable)
        .insert(
          FormTableCompanion.insert(
            id: const Value(10103),
            pokemonId: 37,
            name: 'vulpix-alola',
          ),
        );
    await v3.customStatement('DROP TABLE form_move_table');
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final v4 = AppDatabase(NativeDatabase(file));
    addTearDown(v4.close);

    final form = await v4.select(v4.formTable).getSingle();
    expect(form.name, 'vulpix-alola');
    expect(await v4.select(v4.formMoveTable).get(), isEmpty);

    final version = await v4.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 4);
  });
}

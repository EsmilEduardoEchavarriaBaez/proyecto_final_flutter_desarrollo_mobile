import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';

/// Migración del esquema v2 al v3 (PS-10): agrega columnas sin perder datos.
void main() {
  test('v2 → v3 agrega las columnas nuevas y conserva los datos', () async {
    final directory = await Directory.systemTemp.createTemp('pokedex_v2');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/pokedex.sqlite');

    // Se crea una base v2: el esquema actual sin las columnas de v3.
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
    await v2.customStatement(
      'ALTER TABLE form_table DROP COLUMN shiny_image_url',
    );
    await v2.customStatement('ALTER TABLE evolution_table DROP COLUMN item');
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    // Al abrirla con la app actual se ejecuta onUpgrade(2 → 3).
    final v3 = AppDatabase(NativeDatabase(file));
    addTearDown(v3.close);

    Future<List<String>> columnsOf(String table) async {
      final rows = await v3.customSelect('PRAGMA table_info($table)').get();
      return [for (final row in rows) row.read<String>('name')];
    }

    expect(await columnsOf('form_table'), contains('shiny_image_url'));
    expect(await columnsOf('evolution_table'), contains('item'));

    final form = await v3.select(v3.formTable).getSingle();
    expect(form.name, 'charizard-mega-x');
    expect(form.shinyImageUrl, isNull);

    final version = await v3.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
  });
}

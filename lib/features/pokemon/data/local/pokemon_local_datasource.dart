import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/tables/sync_metadata_table.dart';
import 'pokemon_upsert.dart';

/// Acceso a la base local (Drift) para el catálogo de Pokémon.

typedef PokemonWithTypes = ({PokemonRow row, List<String> types});

class PokemonLocalDataSource {
  PokemonLocalDataSource(this._db);

  final AppDatabase _db;

  /// Catálogo guardado, ordenado por id, con los tipos de cada Pokémon.
  ///
  /// Drift vuelve a emitir la lista cada vez que cambia alguna de las tres
  /// tablas de la consulta; por eso la interfaz se actualiza sola mientras se
  /// descargan las páginas.
  Stream<List<PokemonWithTypes>> watchAll() {
    final pokemon = _db.pokemonTable;
    final link = _db.pokemonTypeTable;
    final type = _db.typeTable;

    final query = _db.select(pokemon).join([
      leftOuterJoin(link, link.pokemonId.equalsExp(pokemon.id)),
      leftOuterJoin(type, type.id.equalsExp(link.typeId)),
    ])..orderBy([OrderingTerm.asc(pokemon.id), OrderingTerm.asc(link.slot)]);

    return query.watch().map((rows) {
      // La consulta devuelve una fila por cada tipo; aquí se agrupan por
      // Pokémon. El mapa conserva el orden de inserción.
      final grouped = <int, PokemonWithTypes>{};
      for (final row in rows) {
        final pokemonRow = row.readTable(pokemon);
        final typeRow = row.readTableOrNull(type);
        final entry = grouped.putIfAbsent(
          pokemonRow.id,
          () => (row: pokemonRow, types: <String>[]),
        );
        if (typeRow != null) entry.types.add(typeRow.name);
      }
      return grouped.values.toList();
    });
  }

  /// Guarda una página de Pokémon con sus tipos, todo en una transacción.
  ///
  /// - Pokémon y tipos: si el id ya existe, se actualiza la fila (upsert).
  /// - Relación Pokémon–tipo: se reemplaza por la nueva, porque los tipos de
  ///   un Pokémon pueden cambiar.
  ///
  /// Nunca se borra una fila de `pokemon_table` para volver a insertarla: eso
  /// dispararía el `ON DELETE CASCADE` de las tablas de detalle.
  ///
  Future<void> upsertAll(List<PokemonUpsert> items) {
    if (items.isEmpty) return Future.value();

    final typesById = {
      for (final item in items)
        for (final type in item.types) type.id: type.name,
    };
    final pokemonIds = [for (final item in items) item.pokemon.id.value];

    return _db.transaction(() async {
      await _db.batch((batch) {
        // Los tipos primero: la relación los referencia con llave foránea.
        batch.insertAllOnConflictUpdate(_db.typeTable, [
          for (final entry in typesById.entries)
            TypeTableCompanion(id: Value(entry.key), name: Value(entry.value)),
        ]);
        batch.insertAllOnConflictUpdate(_db.pokemonTable, [
          for (final item in items) item.pokemon,
        ]);
        batch.deleteWhere(
          _db.pokemonTypeTable,
          (row) => row.pokemonId.isIn(pokemonIds),
        );
        batch.insertAll(_db.pokemonTypeTable, [
          for (final item in items)
            for (var i = 0; i < item.types.length; i++)
              PokemonTypeTableCompanion(
                pokemonId: item.pokemon.id,
                typeId: Value(item.types[i].id),
                slot: Value(i + 1),
              ),
        ]);
      });
    });
  }

  /// Metadatos de sincronización del recurso; `null` si nunca se sincronizó.
  Future<SyncMetadataRow?> getSyncMetadata(String resourceKey) {
    final query = _db.select(_db.syncMetadataTable)
      ..where((table) => table.resourceKey.equals(resourceKey));
    return query.getSingleOrNull();
  }

  /// Guarda el estado de la sincronización del recurso.
  ///
  /// Si no se pasa [lastSuccessAt], la fecha guardada no se modifica: una
  /// sincronización fallida no borra la fecha de la última exitosa.
  Future<void> saveSyncMetadata({
    required String resourceKey,
    required SyncStatus status,
    required int nextOffset,
    DateTime? lastSuccessAt,
  }) {
    return _db
        .into(_db.syncMetadataTable)
        .insertOnConflictUpdate(
          SyncMetadataTableCompanion.insert(
            resourceKey: resourceKey,
            status: status,
            nextOffset: Value(nextOffset),
            lastSuccessAt: Value.absentIfNull(lastSuccessAt),
          ),
        );
  }

  /// Cantidad de Pokémon guardados localmente.
  Future<int> count() async {
    final amount = _db.pokemonTable.id.count();
    final query = _db.selectOnly(_db.pokemonTable)..addColumns([amount]);
    return query.map((row) => row.read(amount) ?? 0).getSingle();
  }
}

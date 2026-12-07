import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/entities/sync_status.dart';
import 'pokemon_detail_record.dart';
import 'pokemon_detail_upsert.dart';
import 'pokemon_upsert.dart';

/// Un Pokémon del catálogo con los nombres de sus tipos, en orden.
typedef PokemonWithTypes = ({PokemonRow row, List<String> types});

/// Acceso a la base local (Drift) para el catálogo y el detalle de Pokémon.
///
/// Es la única clase de la funcionalidad que hace consultas a la base.
class PokemonLocalDataSource {
  PokemonLocalDataSource(this._db);

  final AppDatabase _db;

  /// Recurso de los metadatos de la tabla de tipos.
  static const String typeChartResourceKey = 'type_chart';

  /// Recurso de los metadatos del detalle de un Pokémon.
  static String detailResourceKey(int pokemonId) => 'pokemon_detail:$pokemonId';

  // ---------------------------------------------------------------------------
  // Catálogo
  // ---------------------------------------------------------------------------

  /// Catálogo guardado que cumple [filter], con los tipos de cada Pokémon.
  ///
  /// El filtro y el orden se resuelven en SQL (RNF-REN-02) y usan los índices
  /// de `pokemon_table` (nombre, generación y total base) y el de
  /// `pokemon_type_table` (tipo).
  ///
  /// Drift vuelve a emitir la lista cada vez que cambia alguna de las tablas de
  /// la consulta; por eso la interfaz se actualiza sola mientras se descargan
  /// las páginas.
  Stream<List<PokemonWithTypes>> watchAll({
    PokemonFilter filter = const PokemonFilter(),
  }) {
    final pokemon = _db.pokemonTable;
    final link = _db.pokemonTypeTable;
    final type = _db.typeTable;

    final query = _db.select(pokemon).join([
      leftOuterJoin(link, link.pokemonId.equalsExp(pokemon.id)),
      leftOuterJoin(type, type.id.equalsExp(link.typeId)),
    ]);

    final condition = _filterCondition(filter);
    if (condition != null) query.where(condition);

    // La consulta devuelve una fila por cada tipo; el orden por id y slot
    // deja juntas las filas de cada Pokémon y sus tipos en orden.
    query.orderBy([
      ..._sortTerms(filter.sort),
      OrderingTerm.asc(pokemon.id),
      OrderingTerm.asc(link.slot),
    ]);

    return query.watch().map((rows) {
      // El mapa conserva el orden de inserción, que es el de la consulta.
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

  Expression<bool>? _filterCondition(PokemonFilter filter) {
    final pokemon = _db.pokemonTable;
    final conditions = <Expression<bool>>[];

    final text = filter.nameQuery.trim().toLowerCase();
    if (text.isNotEmpty) {
      conditions.add(
        pokemon.name.like('%${_escapeLike(text)}%', escapeChar: r'\'),
      );
    }

    if (filter.generations.isNotEmpty) {
      conditions.add(pokemon.generation.isIn(filter.generations));
    }

    // Basta con que tenga uno de los tipos elegidos. Se usan alias porque la
    // consulta principal ya une estas tablas para leer los tipos.
    if (filter.types.isNotEmpty) {
      final link = _db.alias(_db.pokemonTypeTable, 'filter_link');
      final type = _db.alias(_db.typeTable, 'filter_type');
      final withType =
          _db.selectOnly(link).join([
              innerJoin(type, type.id.equalsExp(link.typeId)),
            ])
            ..addColumns([link.pokemonId])
            ..where(type.name.isIn(filter.types));
      conditions.add(pokemon.id.isInQuery(withType));
    }

    if (conditions.isEmpty) return null;
    return conditions.reduce((a, b) => a & b);
  }

  List<OrderingTerm> _sortTerms(PokemonSort sort) {
    final pokemon = _db.pokemonTable;
    return switch (sort) {
      PokemonSort.number => [OrderingTerm.asc(pokemon.dexNumber)],
      PokemonSort.name => [OrderingTerm.asc(pokemon.name)],
      // Primero los de mayor total; a igual total, por número.
      PokemonSort.baseTotal => [
        OrderingTerm.desc(pokemon.baseTotal),
        OrderingTerm.asc(pokemon.dexNumber),
      ],
    };
  }

  /// Escapa los comodines de LIKE para que `%` y `_` se busquen como texto.
  static String _escapeLike(String text) => text
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  /// Guarda una página de Pokémon con sus tipos, todo en una transacción.
  ///
  /// - Pokémon y tipos: si el id ya existe, se actualiza la fila (upsert).
  /// - Relación Pokémon–tipo: se reemplaza por la nueva, porque los tipos de
  ///   un Pokémon pueden cambiar.
  ///
  /// Nunca se borra una fila de `pokemon_table` para volver a insertarla: eso
  /// dispararía el `ON DELETE CASCADE` de las tablas de detalle.
  Future<void> upsertAll(List<PokemonUpsert> items) {
    if (items.isEmpty) return Future.value();

    return _db.transaction(() async {
      await _db.batch((batch) {
        for (final item in items) {
          _upsertPokemon(batch, item);
        }
      });
    });
  }

  /// Escribe en [batch] la fila del Pokémon, sus tipos y la relación entre
  /// ambos. Los tipos van primero: la relación los referencia con llave
  /// foránea.
  void _upsertPokemon(Batch batch, PokemonUpsert item) {
    final id = item.pokemon.id.value;
    batch.insertAllOnConflictUpdate(_db.typeTable, [
      for (final type in item.types)
        TypeTableCompanion(id: Value(type.id), name: Value(type.name)),
    ]);
    batch.insertAllOnConflictUpdate(_db.pokemonTable, [item.pokemon]);
    batch.deleteWhere(_db.pokemonTypeTable, (row) => row.pokemonId.equals(id));
    batch.insertAll(_db.pokemonTypeTable, [
      for (var i = 0; i < item.types.length; i++)
        PokemonTypeTableCompanion(
          pokemonId: Value(id),
          typeId: Value(item.types[i].id),
          slot: Value(i + 1),
        ),
    ]);
  }

  /// Cantidad de Pokémon guardados localmente.
  Future<int> count() async {
    final amount = _db.pokemonTable.id.count();
    final query = _db.selectOnly(_db.pokemonTable)..addColumns([amount]);
    return query.map((row) => row.read(amount) ?? 0).getSingle();
  }

  /// Observa la cantidad de Pokémon guardados localmente.
  Stream<int> watchCount() {
    final amount = _db.pokemonTable.id.count();
    final query = _db.selectOnly(_db.pokemonTable)..addColumns([amount]);
    return query.map((row) => row.read(amount) ?? 0).watchSingle();
  }

  /// Lectura puntual de todo el catálogo local con sus tipos ordenados, para
  /// verificar integridad contra PokeAPI (OF-19).
  Future<List<PokemonWithTypes>> readAllWithTypes() {
    return watchAll().first;
  }

  // ---------------------------------------------------------------------------
  // Detalle
  // ---------------------------------------------------------------------------

  /// Guarda el detalle de un Pokémon en una sola transacción (RNF-RES-04).
  ///
  /// Cada tabla del detalle se reemplaza completa para ese Pokémon, así una
  /// actualización nunca deja mezclados datos viejos y nuevos. Las tablas
  /// compartidas (tipos, habilidades, movimientos, grupos huevo) se
  /// actualizan con upsert. Al final se registra la fecha en los metadatos.
  Future<void> saveDetail(PokemonDetailUpsert detail) {
    final id = detail.pokemonId;

    return _db.transaction(() async {
      await _db.batch((batch) {
        _upsertPokemon(batch, detail.pokemon);

        batch.deleteWhere(_db.statTable, (row) => row.pokemonId.equals(id));
        batch.insertAll(_db.statTable, detail.stats);

        batch.insertAllOnConflictUpdate(_db.abilityTable, detail.abilities);
        batch.deleteWhere(
          _db.pokemonAbilityTable,
          (row) => row.pokemonId.equals(id),
        );
        batch.insertAll(_db.pokemonAbilityTable, detail.pokemonAbilities);

        batch.insertAllOnConflictUpdate(_db.moveTable, detail.moves);
        batch.deleteWhere(
          _db.pokemonMoveTable,
          (row) => row.pokemonId.equals(id),
        );
        batch.insertAll(_db.pokemonMoveTable, detail.pokemonMoves);

        batch.insertAllOnConflictUpdate(_db.eggGroupTable, detail.eggGroups);
        batch.deleteWhere(
          _db.pokemonEggGroupTable,
          (row) => row.pokemonId.equals(id),
        );
        batch.insertAll(_db.pokemonEggGroupTable, detail.pokemonEggGroups);

        // Los tipos de las variantes antes que sus formas (llave foránea).
        batch.insertAllOnConflictUpdate(_db.typeTable, [
          for (final form in detail.forms)
            for (final type in form.types)
              TypeTableCompanion(id: Value(type.id), name: Value(type.name)),
        ]);
        // Al borrar las formas, ON DELETE CASCADE borra también sus tipos.
        batch.deleteWhere(_db.formTable, (row) => row.pokemonId.equals(id));
        batch.insertAll(_db.formTable, [
          for (final form in detail.forms) form.form,
        ]);
        batch.insertAll(_db.formTypeTable, [
          for (final form in detail.forms)
            for (var i = 0; i < form.types.length; i++)
              FormTypeTableCompanion(
                formId: form.form.id,
                typeId: Value(form.types[i].id),
                slot: Value(i + 1),
              ),
        ]);
        batch.insertAll(_db.formMoveTable, [
          for (final form in detail.forms) ...form.moves,
        ]);
      });

      await _replaceEvolutions(detail);

      await saveSyncMetadata(
        resourceKey: detailResourceKey(id),
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: DateTime.now(),
      );
    });
  }

  /// Reemplaza las aristas de la cadena evolutiva del Pokémon.
  ///
  /// Solo se guardan las que unen dos Pokémon que ya están en el catálogo
  /// local: `evolution_table` tiene llaves foráneas a `pokemon_table`. Con el
  /// catálogo completo descargado, la cadena queda entera.
  Future<void> _replaceEvolutions(PokemonDetailUpsert detail) async {
    final chain = detail.evolutionChainIds;
    if (chain.isEmpty) return;

    final evolution = _db.evolutionTable;
    await (_db.delete(evolution)..where(
          (row) => row.fromPokemonId.isIn(chain) | row.toPokemonId.isIn(chain),
        ))
        .go();

    final pokemonId = _db.pokemonTable.id;
    final known =
        await (_db.selectOnly(_db.pokemonTable)
              ..addColumns([pokemonId])
              ..where(pokemonId.isIn(chain)))
            .map((row) => row.read(pokemonId)!)
            .get();
    final knownIds = known.toSet();

    await _db.batch((batch) {
      batch.insertAll(evolution, [
        for (final edge in detail.evolutions)
          if (knownIds.contains(edge.fromPokemonId.value) &&
              knownIds.contains(edge.toPokemonId.value))
            edge,
      ]);
    });
  }

  /// Observa el detalle de un Pokémon. Emite `null` mientras no se haya
  /// descargado nunca.
  ///
  /// Vuelve a emitir cada vez que cambia alguna de las tablas del detalle: por
  /// eso la pantalla se actualiza sola cuando termina la descarga.
  Stream<PokemonDetailRecord?> watchDetail(int pokemonId) {
    final changes = _db.customSelect(
      'SELECT 1',
      readsFrom: {
        _db.pokemonTable,
        _db.pokemonTypeTable,
        _db.typeTable,
        _db.statTable,
        _db.abilityTable,
        _db.pokemonAbilityTable,
        _db.moveTable,
        _db.pokemonMoveTable,
        _db.eggGroupTable,
        _db.pokemonEggGroupTable,
        _db.evolutionTable,
        _db.formTable,
        _db.formTypeTable,
        _db.formMoveTable,
        _db.typeMatchupTable,
        _db.syncMetadataTable,
      },
    );
    return changes.watch().asyncMap((_) => readDetail(pokemonId));
  }

  /// Lee el detalle guardado de un Pokémon; `null` si nunca se descargó.
  Future<PokemonDetailRecord?> readDetail(int pokemonId) async {
    final metadata = await getSyncMetadata(detailResourceKey(pokemonId));
    final updatedAt = metadata?.lastSuccessAt;
    if (updatedAt == null) return null;

    final pokemonRow = await (_db.select(
      _db.pokemonTable,
    )..where((row) => row.id.equals(pokemonId))).getSingleOrNull();
    if (pokemonRow == null) return null;

    final types = await _typesOf(pokemonId);

    return PokemonDetailRecord(
      pokemon: (row: pokemonRow, types: [for (final t in types) t.name]),
      stats: await (_db.select(
        _db.statTable,
      )..where((row) => row.pokemonId.equals(pokemonId))).get(),
      abilities: await _abilitiesOf(pokemonId),
      moves: await _movesOf(pokemonId),
      eggGroups: await _eggGroupsOf(pokemonId),
      evolutions: await _evolutionChainOf(pokemonId),
      forms: await _formsOf(pokemonId),
      typeMatchups: await _matchupsAgainst([for (final t in types) t.id]),
      updatedAt: updatedAt,
    );
  }

  Future<List<({int id, String name})>> _typesOf(int pokemonId) async {
    final link = _db.pokemonTypeTable;
    final type = _db.typeTable;
    final rows =
        await (_db.select(link).join([
                innerJoin(type, type.id.equalsExp(link.typeId)),
              ])
              ..where(link.pokemonId.equals(pokemonId))
              ..orderBy([OrderingTerm.asc(link.slot)]))
            .get();
    return [
      for (final row in rows)
        (id: row.readTable(type).id, name: row.readTable(type).name),
    ];
  }

  Future<List<({PokemonAbilityRow link, AbilityRow ability})>> _abilitiesOf(
    int pokemonId,
  ) async {
    final link = _db.pokemonAbilityTable;
    final ability = _db.abilityTable;
    final rows =
        await (_db.select(link).join([
                innerJoin(ability, ability.id.equalsExp(link.abilityId)),
              ])
              ..where(link.pokemonId.equals(pokemonId))
              ..orderBy([OrderingTerm.asc(link.slot)]))
            .get();
    return [
      for (final row in rows)
        (link: row.readTable(link), ability: row.readTable(ability)),
    ];
  }

  /// Movimientos en el orden en que se guardaron, que es el de PokeAPI:
  /// version group más antiguo primero y, dentro de cada uno, por nivel.
  Future<List<({PokemonMoveRow link, String name})>> _movesOf(
    int pokemonId,
  ) async {
    final link = _db.pokemonMoveTable;
    final move = _db.moveTable;
    final rows =
        await (_db.select(link).join([
                innerJoin(move, move.id.equalsExp(link.moveId)),
              ])
              ..where(link.pokemonId.equals(pokemonId))
              ..orderBy([OrderingTerm.asc(link.rowId)]))
            .get();
    return [
      for (final row in rows)
        (link: row.readTable(link), name: row.readTable(move).name),
    ];
  }

  Future<List<String>> _eggGroupsOf(int pokemonId) async {
    final link = _db.pokemonEggGroupTable;
    final group = _db.eggGroupTable;
    final rows =
        await (_db.select(link).join([
                innerJoin(group, group.id.equalsExp(link.eggGroupId)),
              ])
              ..where(link.pokemonId.equals(pokemonId))
              ..orderBy([OrderingTerm.asc(group.id)]))
            .get();
    return [for (final row in rows) row.readTable(group).name];
  }

  /// Aristas de la cadena evolutiva que contiene a [pokemonId], incluidas las
  /// ramas (de Eevee salen ocho).
  ///
  /// La tabla no guarda a qué cadena pertenece cada arista, así que se leen
  /// todas (son pocas) y se recorre el grafo desde el Pokémon.
  Future<List<({EvolutionRow edge, String fromName, String toName})>>
  _evolutionChainOf(int pokemonId) async {
    final evolution = _db.evolutionTable;
    final from = _db.alias(_db.pokemonTable, 'evolution_from');
    final to = _db.alias(_db.pokemonTable, 'evolution_to');
    final rows =
        await (_db.select(evolution).join([
              innerJoin(from, from.id.equalsExp(evolution.fromPokemonId)),
              innerJoin(to, to.id.equalsExp(evolution.toPokemonId)),
            ])..orderBy([
              OrderingTerm.asc(evolution.fromPokemonId),
              OrderingTerm.asc(evolution.toPokemonId),
            ]))
            .get();
    final edges = [
      for (final row in rows)
        (
          edge: row.readTable(evolution),
          fromName: row.readTable(from).name,
          toName: row.readTable(to).name,
        ),
    ];

    final members = {pokemonId};
    var grew = true;
    while (grew) {
      grew = false;
      for (final item in edges) {
        final edge = item.edge;
        if (members.contains(edge.fromPokemonId) ||
            members.contains(edge.toPokemonId)) {
          grew = members.add(edge.fromPokemonId) | grew;
          grew = members.add(edge.toPokemonId) | grew;
        }
      }
    }
    return [
      for (final item in edges)
        if (members.contains(item.edge.fromPokemonId)) item,
    ];
  }

  Future<
    List<
      ({
        FormRow form,
        List<String> types,
        List<({FormMoveRow link, String name})> moves,
      })
    >
  >
  _formsOf(int pokemonId) async {
    final form = _db.formTable;
    final link = _db.formTypeTable;
    final type = _db.typeTable;
    final rows =
        await (_db.select(form).join([
                leftOuterJoin(link, link.formId.equalsExp(form.id)),
                leftOuterJoin(type, type.id.equalsExp(link.typeId)),
              ])
              ..where(form.pokemonId.equals(pokemonId))
              ..orderBy([
                OrderingTerm.asc(form.id),
                OrderingTerm.asc(link.slot),
              ]))
            .get();

    final grouped = <int, ({FormRow form, List<String> types})>{};
    for (final row in rows) {
      final formRow = row.readTable(form);
      final typeRow = row.readTableOrNull(type);
      final entry = grouped.putIfAbsent(
        formRow.id,
        () => (form: formRow, types: <String>[]),
      );
      if (typeRow != null) entry.types.add(typeRow.name);
    }

    final formIds = grouped.keys.toList();
    final movesByForm = <int, List<({FormMoveRow link, String name})>>{};
    if (formIds.isNotEmpty) {
      final formMove = _db.formMoveTable;
      final move = _db.moveTable;
      final moveRows =
          await (_db.select(formMove).join([
                  innerJoin(move, move.id.equalsExp(formMove.moveId)),
                ])
                ..where(formMove.formId.isIn(formIds))
                ..orderBy([OrderingTerm.asc(formMove.rowId)]))
              .get();
      for (final row in moveRows) {
        final linkRow = row.readTable(formMove);
        movesByForm.putIfAbsent(linkRow.formId, () => []).add((
          link: linkRow,
          name: row.readTable(move).name,
        ));
      }
    }

    return [
      for (final entry in grouped.values)
        (
          form: entry.form,
          types: entry.types,
          moves: movesByForm[entry.form.id] ?? const [],
        ),
    ];
  }

  /// Multiplicadores de cada tipo atacante contra los tipos del Pokémon.
  Future<List<({String attackingType, int defendingTypeId, double multiplier})>>
  _matchupsAgainst(List<int> defendingTypeIds) async {
    if (defendingTypeIds.isEmpty) return const [];
    final matchup = _db.typeMatchupTable;
    final attacking = _db.alias(_db.typeTable, 'attacking_type');
    final rows =
        await (_db.select(matchup).join([
                innerJoin(
                  attacking,
                  attacking.id.equalsExp(matchup.attackingTypeId),
                ),
              ])
              ..where(matchup.defendingTypeId.isIn(defendingTypeIds))
              ..orderBy([OrderingTerm.asc(matchup.attackingTypeId)]))
            .get();
    return [
      for (final row in rows)
        (
          attackingType: row.readTable(attacking).name,
          defendingTypeId: row.readTable(matchup).defendingTypeId,
          multiplier: row.readTable(matchup).multiplier,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Tabla de tipos
  // ---------------------------------------------------------------------------

  /// Guarda la tabla de efectividad entre tipos y la marca como descargada.
  Future<void> saveTypeChart({
    required List<TypeTableCompanion> types,
    required List<TypeMatchupTableCompanion> matchups,
  }) {
    return _db.transaction(() async {
      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(_db.typeTable, types);
        batch.insertAllOnConflictUpdate(_db.typeMatchupTable, matchups);
      });
      await saveSyncMetadata(
        resourceKey: typeChartResourceKey,
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: DateTime.now(),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Metadatos de sincronización
  // ---------------------------------------------------------------------------

  /// Metadatos de sincronización del recurso; `null` si nunca se sincronizó.
  Future<SyncMetadataRow?> getSyncMetadata(String resourceKey) {
    final query = _db.select(_db.syncMetadataTable)
      ..where((table) => table.resourceKey.equals(resourceKey));
    return query.getSingleOrNull();
  }

  /// Observa los metadatos de sincronización del recurso en tiempo real.
  Stream<SyncMetadataRow?> watchSyncMetadata(String resourceKey) {
    final query = _db.select(_db.syncMetadataTable)
      ..where((table) => table.resourceKey.equals(resourceKey));
    return query.watchSingleOrNull();
  }

  /// Guarda el estado de la sincronización del recurso.
  ///
  /// Si no se pasa [lastSuccessAt], la fecha guardada no se modifica: una
  /// sincronización fallida no borra la fecha de la última exitosa.
  Future<void> saveSyncMetadata({
    required String resourceKey,
    required SyncState status,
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
}

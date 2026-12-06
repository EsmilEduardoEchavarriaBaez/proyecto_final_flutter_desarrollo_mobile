import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/repositories/favorite_repository.dart';

/// Favoritos guardados en `favorite_table` (RF-FAV-01 a RF-FAV-04).
///
/// Solo guarda ids. Los datos de cada Pokémon se leen del catálogo local, así
/// los favoritos siguen disponibles sin conexión y tras reiniciar la app.
class FavoriteRepositoryImpl implements FavoriteRepository {
  FavoriteRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<Set<int>> watchFavoriteIds() {
    return _db
        .select(_db.favoriteTable)
        .watch()
        .map((rows) => rows.map((row) => row.pokemonId).toSet());
  }

  /// Favoritos con sus tipos, del más reciente al más antiguo.
  ///
  /// Es una sola consulta reactiva: Drift vuelve a emitir cuando cambia
  /// `favorite_table`, `pokemon_table` o la relación de tipos.
  @override
  Stream<List<Pokemon>> watchFavorites() {
    final pokemon = _db.pokemonTable;
    final favorite = _db.favoriteTable;
    final link = _db.pokemonTypeTable;
    final type = _db.typeTable;

    final query =
        _db.select(pokemon).join([
          innerJoin(favorite, favorite.pokemonId.equalsExp(pokemon.id)),
          leftOuterJoin(link, link.pokemonId.equalsExp(pokemon.id)),
          leftOuterJoin(type, type.id.equalsExp(link.typeId)),
        ])..orderBy([
          OrderingTerm.desc(favorite.createdAt),
          OrderingTerm.asc(link.slot),
        ]);

    return query.watch().map((rows) {
      final grouped = <int, ({PokemonRow row, List<String> types})>{};
      for (final row in rows) {
        final pokemonRow = row.readTable(pokemon);
        final typeRow = row.readTableOrNull(type);
        final entry = grouped.putIfAbsent(
          pokemonRow.id,
          () => (row: pokemonRow, types: <String>[]),
        );
        if (typeRow != null) entry.types.add(typeRow.name);
      }
      return [
        for (final entry in grouped.values)
          Pokemon(
            id: entry.row.id,
            dexNumber: entry.row.dexNumber,
            name: entry.row.name,
            types: entry.types,
            imageUrl: entry.row.imageUrl,
          ),
      ];
    });
  }

  /// Marca o desmarca un favorito. Es un solo paso dentro de la base, así que
  /// dos toques seguidos no pueden dejar el estado a medias.
  @override
  Future<void> toggle(int pokemonId) async {
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.favoriteTable,
      )..where((t) => t.pokemonId.equals(pokemonId))).getSingleOrNull();

      if (existing == null) {
        await _db
            .into(_db.favoriteTable)
            .insert(FavoriteTableCompanion(pokemonId: Value(pokemonId)));
      } else {
        await (_db.delete(
          _db.favoriteTable,
        )..where((t) => t.pokemonId.equals(pokemonId))).go();
      }
    });
  }
}

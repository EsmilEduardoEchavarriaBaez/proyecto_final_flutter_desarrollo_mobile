import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_upsert.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/favorite_repository_impl.dart';

void main() {
  late AppDatabase db;
  late FavoriteRepositoryImpl favorites;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    favorites = FavoriteRepositoryImpl(db);

    await PokemonLocalDataSource(db).upsertAll([
      PokemonUpsert(
        pokemon: PokemonTableCompanion.insert(
          id: const Value(1),
          dexNumber: 1,
          name: 'bulbasaur',
          generation: 1,
        ),
        types: const [(id: 12, name: 'grass')],
      ),
      PokemonUpsert(
        pokemon: PokemonTableCompanion.insert(
          id: const Value(4),
          dexNumber: 4,
          name: 'charmander',
          generation: 1,
        ),
        types: const [(id: 10, name: 'fire')],
      ),
    ]);
  });

  tearDown(() => db.close());

  test('toggle añade y quita un favorito', () async {
    await favorites.toggle(1);
    expect(await favorites.watchFavoriteIds().first, {1});

    await favorites.toggle(1);
    expect(await favorites.watchFavoriteIds().first, isEmpty);
  });

  test(
    'watchFavorites devuelve los datos del catálogo con sus tipos',
    () async {
      await favorites.toggle(4);

      final list = await favorites.watchFavorites().first;
      expect(list.single.name, 'charmander');
      expect(list.single.types, ['fire']);
    },
  );

  test('los favoritos sobreviven a una nueva conexión a la base', () async {
    await favorites.toggle(1);
    final ids = await favorites.watchFavoriteIds().first;
    expect(ids, {1});
  });
}

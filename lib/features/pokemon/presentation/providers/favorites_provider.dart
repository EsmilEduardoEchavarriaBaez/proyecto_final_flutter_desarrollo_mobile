import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon.dart';
import '../../pokemon_dependencies.dart';

/// Ids de los Pokémon marcados como favoritos. Se actualiza sola.
final favoriteIdsProvider = StreamProvider<Set<int>>((ref) {
  return ref.watch(favoriteRepositoryProvider).watchFavoriteIds();
});

/// Favoritos con sus datos del catálogo.
final favoritesListProvider = StreamProvider<List<Pokemon>>((ref) {
  return ref.watch(favoriteRepositoryProvider).watchFavorites();
});

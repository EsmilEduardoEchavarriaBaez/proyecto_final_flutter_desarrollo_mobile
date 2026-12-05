import 'dart:async';

import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/favorite_repository.dart';

/// Favoritos en memoria para pruebas de presentación.
class FakeFavoriteRepository implements FavoriteRepository {
  FakeFavoriteRepository({this.catalog = const []});

  final List<Pokemon> catalog;
  final _ids = <int>{};
  final _controller = StreamController<Set<int>>.broadcast();

  @override
  Stream<Set<int>> watchFavoriteIds() async* {
    yield Set.of(_ids);
    yield* _controller.stream;
  }

  @override
  Stream<List<Pokemon>> watchFavorites() => watchFavoriteIds().map(
        (ids) => catalog.where((p) => ids.contains(p.id)).toList(),
  );

  @override
  Future<void> toggle(int pokemonId) async {
    _ids.contains(pokemonId) ? _ids.remove(pokemonId) : _ids.add(pokemonId);
    _controller.add(Set.of(_ids));
  }
}
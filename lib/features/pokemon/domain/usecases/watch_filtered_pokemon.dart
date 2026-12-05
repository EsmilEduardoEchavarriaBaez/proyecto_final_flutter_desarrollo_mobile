import '../entities/pokemon.dart';
import '../entities/pokemon_filter.dart';
import '../filter/pokemon_filter_rules.dart';
import '../repositories/pokemon_repository.dart';

/// Observa el catálogo local aplicando un filtro (RF-FIL-01, RF-FIL-03).
///
/// Pide los datos al repositorio y aplica las reglas de dominio. Cuando el
/// a una llamada directa sin cambiar la presentación.
class WatchFilteredPokemon {
  const WatchFilteredPokemon(this._repository);

  final PokemonRepository _repository;

  Stream<List<Pokemon>> call(PokemonFilter filter) {
    return _repository
        .watchPokemon(filter)
        .map((items) => applyFilter(items, filter));
  }
}
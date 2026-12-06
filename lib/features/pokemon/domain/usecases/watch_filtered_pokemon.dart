import '../entities/pokemon.dart';
import '../entities/pokemon_filter.dart';
import '../repositories/pokemon_repository.dart';

/// Observa el catálogo local aplicando un filtro (RF-FIL-01, RF-FIL-03).
///
/// Delega el filtrado y la ordenación directamente en el repositorio (que en
/// producción los resuelve en SQL con índices, `RNF-REN-02`), sin repetir el
/// trabajo en memoria.
class WatchFilteredPokemon {
  const WatchFilteredPokemon(this._repository);

  final PokemonRepository _repository;

  Stream<List<Pokemon>> call(PokemonFilter filter) {
    return _repository.watchPokemon(filter);
  }
}

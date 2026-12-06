import '../entities/pokemon.dart';
import '../entities/pokemon_filter.dart';

/// Último número de la Pokédex nacional de cada generación (1 a 9).
const List<int> _lastDexOfGeneration = [
  151,
  251,
  386,
  493,
  649,
  721,
  809,
  905,
  1025,
];

/// Generación a la que pertenece un número de la Pokédex nacional.
///
/// Única fuente de verdad del dominio, reutilizada por `PokemonMapper` y los
/// filtros en memoria/pruebas.
int generationOf(int dexNumber) {
  for (var i = 0; i < _lastDexOfGeneration.length; i++) {
    if (dexNumber <= _lastDexOfGeneration[i]) return i + 1;
  }
  return _lastDexOfGeneration.length;
}

/// Indica si un Pokémon cumple el texto, los tipos y las generaciones del filtro.
bool matchesFilter(Pokemon pokemon, PokemonFilter filter) {
  final query = filter.nameQuery.trim().toLowerCase();

  if (query.isNotEmpty && !pokemon.name.toLowerCase().contains(query)) {
    return false;
  }
  if (filter.types.isNotEmpty && !pokemon.types.any(filter.types.contains)) {
    return false;
  }
  if (filter.generations.isNotEmpty &&
      !filter.generations.contains(generationOf(pokemon.dexNumber))) {
    return false;
  }
  return true;
}

/// Ordena una lista según el criterio. Devuelve una copia nueva.
List<Pokemon> sortPokemon(List<Pokemon> pokemon, PokemonSort sort) {
  final sorted = [...pokemon];
  switch (sort) {
    case PokemonSort.number:
      sorted.sort((a, b) => a.dexNumber.compareTo(b.dexNumber));
    case PokemonSort.name:
      sorted.sort((a, b) => a.name.compareTo(b.name));
    case PokemonSort.baseTotal:
      // Primero los de mayor total; a igual total, por número.
      sorted.sort((a, b) {
        final byTotal = b.baseTotal.compareTo(a.baseTotal);
        return byTotal != 0 ? byTotal : a.dexNumber.compareTo(b.dexNumber);
      });
  }
  return sorted;
}

/// Filtra y ordena una lista ya cargada.
List<Pokemon> applyFilter(List<Pokemon> pokemon, PokemonFilter filter) {
  final matching = pokemon.where((p) => matchesFilter(p, filter)).toList();
  return sortPokemon(matching, filter.sort);
}

/// Cantidad de filtros activos para el contador del botón. No cuenta el texto
/// de búsqueda, que tiene su propio campo.
int activeFilterCount(PokemonFilter filter) {
  return filter.types.length +
      filter.generations.length +
      (filter.sort == PokemonSort.number ? 0 : 1);
}

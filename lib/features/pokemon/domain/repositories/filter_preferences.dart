import '../entities/pokemon_filter.dart';

/// Guarda y recupera el filtro del usuario entre sesiones (RF-FIL-04).
abstract class FilterPreferences {
  /// Filtro guardado, o `null` si no hay nada o no se pudo leer.
  Future<PokemonFilter?> load();

  Future<void> save(PokemonFilter filter);
}

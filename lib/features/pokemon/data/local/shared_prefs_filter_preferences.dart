import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/pokemon_filter.dart';
import '../../domain/repositories/filter_preferences.dart';

/// Filtro guardado con `shared_preferences`.
///
/// Si el almacenamiento falla, la app sigue con el filtro por defecto: un
/// fallo aquí nunca debe impedir que se vea el catálogo.
class SharedPrefsFilterPreferences implements FilterPreferences {
  static const _queryKey = 'filter.query';
  static const _typesKey = 'filter.types';
  static const _generationsKey = 'filter.generations';
  static const _sortKey = 'filter.sort';

  @override
  Future<PokemonFilter?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final query = prefs.getString(_queryKey) ?? '';
      final types = prefs.getStringList(_typesKey) ?? const <String>[];
      final generations =
          prefs.getStringList(_generationsKey) ?? const <String>[];

      return PokemonFilter(
        nameQuery: query,
        types: types.toSet(),
        generations: generations.map(int.parse).toSet(),
        sort:
            PokemonSort.values.asNameMap()[prefs.getString(_sortKey)] ??
            PokemonSort.number,
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(PokemonFilter filter) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_queryKey, filter.nameQuery);
      await prefs.setStringList(_typesKey, filter.types.toList()..sort());
      await prefs.setStringList(
        _generationsKey,
        filter.generations.map((g) => '$g').toList()..sort(),
      );
      await prefs.setString(_sortKey, filter.sort.name);
    } on Object {
      // Sin persistencia la app sigue funcionando; el filtro solo no se recuerda.
    }
  }
}

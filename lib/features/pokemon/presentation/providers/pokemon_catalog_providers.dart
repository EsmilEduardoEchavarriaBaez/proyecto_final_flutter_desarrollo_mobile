import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/usecases/watch_filtered_pokemon.dart';
import '../../pokemon_dependencies.dart';

class PokemonFilterNotifier extends Notifier<PokemonFilter> {
  /// Si el usuario cambió algo antes de que termine de leerse lo guardado,
  /// la lectura no debe pisar esa elección.
  bool _userChanged = false;

  @override
  PokemonFilter build() {
    unawaited(_restore());
    return const PokemonFilter();
  }

  Future<void> _restore() async {
    final saved = await ref.read(filterPreferencesProvider).load();
    if (saved == null || _userChanged) return;
    state = saved.copyWith(nameQuery: state.nameQuery);
  }

  void _update(PokemonFilter next) {
    _userChanged = true;
    state = next;
    unawaited(ref.read(filterPreferencesProvider).save(next));
  }

  /// El texto de búsqueda no se guarda entre sesiones.
  void setQuery(String value) => state = state.copyWith(nameQuery: value);

  void setTypes(Set<String> value) => _update(state.copyWith(types: value));

  void setGenerations(Set<int> value) =>
      _update(state.copyWith(generations: value));

  void setSort(PokemonSort value) => _update(state.copyWith(sort: value));

  /// Quita tipos, generaciones y orden. Conserva el texto de búsqueda.
  void clearFilters() => _update(PokemonFilter(nameQuery: state.nameQuery));
}

final pokemonFilterProvider =
    NotifierProvider<PokemonFilterNotifier, PokemonFilter>(
      PokemonFilterNotifier.new,
    );

/// Caso de uso cableado con el repositorio que entrega `pokemon_dependencies`.
final watchFilteredPokemonProvider = Provider<WatchFilteredPokemon>((ref) {
  return WatchFilteredPokemon(ref.watch(pokemonRepositoryProvider));
});

/// Catálogo local que cumple el filtro actual.
final pokemonListProvider = StreamProvider<List<Pokemon>>((ref) {
  final filter = ref.watch(pokemonFilterProvider);
  return ref.watch(watchFilteredPokemonProvider)(filter);
});

/// Cantidad de Pokémon guardados sin filtro, para el aviso de catálogo parcial
/// (RF-FIL-05). Es un stream para que se actualice mientras se descarga.
final localPokemonCountProvider = StreamProvider<int>((ref) {
  return ref
      .watch(pokemonRepositoryProvider)
      .watchPokemon(const PokemonFilter())
      .map((items) => items.length);
});

// Estado de sincronización: sin cambios.
final catalogSyncProvider = AsyncNotifierProvider<CatalogSyncController, void>(
  CatalogSyncController.new,
  retry: (retryCount, error) => null,
);

class CatalogSyncController extends AsyncNotifier<void> {
  @override
  Future<void> build() {
    return ref.watch(pokemonRepositoryProvider).syncCatalog();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(pokemonRepositoryProvider).syncCatalog(force: true),
    );
  }
}

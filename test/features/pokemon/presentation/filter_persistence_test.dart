import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/providers/pokemon_catalog_providers.dart';
import '../../../helpers/fake_filter_preferences.dart';

void main() {
  test('guardar un tipo llama a save con ese tipo', () async {
    final prefs = FakeFilterPreferences();
    final container = ProviderContainer(
      overrides: [filterPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    container.read(pokemonFilterProvider.notifier).setTypes({'fire'});

    expect(prefs.stored?.types, {'fire'});
  });

  test('al abrir la app se restaura el filtro guardado', () async {
    final prefs = FakeFilterPreferences(
      stored: const PokemonFilter(types: {'water'}, sort: PokemonSort.name),
    );
    final container = ProviderContainer(
      overrides: [filterPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    container.read(pokemonFilterProvider);
    await Future<void>.delayed(Duration.zero);

    final filter = container.read(pokemonFilterProvider);
    expect(filter.types, {'water'});
    expect(filter.sort, PokemonSort.name);
  });

  test('una elección del usuario no la pisa la restauración tardía', () async {
    final prefs = FakeFilterPreferences(
      stored: const PokemonFilter(types: {'water'}),
    );
    final container = ProviderContainer(
      overrides: [filterPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(pokemonFilterProvider.notifier);
    notifier.setTypes({'fire'});
    await Future<void>.delayed(Duration.zero);

    expect(container.read(pokemonFilterProvider).types, {'fire'});
  });

  test(
    'el texto de búsqueda se guarda y restaura entre sesiones (RF-FIL-04)',
    () async {
      final prefs = FakeFilterPreferences();
      final container = ProviderContainer(
        overrides: [filterPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      container.read(pokemonFilterProvider.notifier).setQuery('pika');

      expect(prefs.stored?.nameQuery, 'pika');

      final restoredContainer = ProviderContainer(
        overrides: [filterPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(restoredContainer.dispose);

      restoredContainer.read(pokemonFilterProvider);
      await Future<void>.delayed(Duration.zero);

      expect(restoredContainer.read(pokemonFilterProvider).nameQuery, 'pika');
    },
  );
}

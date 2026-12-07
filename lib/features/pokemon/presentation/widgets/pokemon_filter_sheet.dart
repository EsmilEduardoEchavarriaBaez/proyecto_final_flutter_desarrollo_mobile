import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon_filter.dart';
import '../../domain/filter/pokemon_filter_rules.dart';
import '../providers/pokemon_catalog_providers.dart';
import 'pokemon_type_chip.dart';

/// Abre la hoja de filtros sobre la pantalla actual (RF-FIL-01, RF-FIL-03).
Future<void> showPokemonFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const PokemonFilterSheet(),
  );
}

class PokemonFilterSheet extends ConsumerWidget {
  const PokemonFilterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(pokemonFilterProvider);
    final notifier = ref.read(pokemonFilterProvider.notifier);
    final theme = Theme.of(context);
    final count = activeFilterCount(filter);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filtros', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              count == 0
                  ? 'Sin filtros activos'
                  : count == 1
                  ? '1 filtro activo'
                  : '$count filtros activos',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            Text('Tipo', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in pokemonTypeKeys)
                  FilterChip(
                    label: Text(pokemonTypeLabel(type)),
                    selected: filter.types.contains(type),
                    onSelected: (selected) {
                      final next = {...filter.types};
                      if (selected) {
                        next.add(type);
                      } else {
                        next.remove(type);
                      }
                      notifier.setTypes(next);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),

            Text('Generación', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var gen = 1; gen <= 9; gen++)
                  FilterChip(
                    label: Text('Gen $gen'),
                    selected: filter.generations.contains(gen),
                    onSelected: (selected) {
                      final next = {...filter.generations};
                      if (selected) {
                        next.add(gen);
                      } else {
                        next.remove(gen);
                      }
                      notifier.setGenerations(next);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),

            Text('Ordenar por', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<PokemonSort>(
              segments: const [
                ButtonSegment(value: PokemonSort.number, label: Text('Número')),
                ButtonSegment(value: PokemonSort.name, label: Text('Nombre')),
                ButtonSegment(
                  value: PokemonSort.baseTotal,
                  label: Text('Total base'),
                ),
              ],
              selected: {filter.sort},
              onSelectionChanged: (selection) =>
                  notifier.setSort(selection.first),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: count == 0 ? null : notifier.clearFilters,
                    child: const Text('Limpiar filtros'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Ver resultados'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

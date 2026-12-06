import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';

/// Línea evolutiva con su disparador (RF-DET-04).
///
/// Por ahora muestra ids de la Pokédex porque la entidad solo guarda ids.
/// Cuando la capa data entregue nombres, se cambia el título de cada fila.
class EvolutionsSection extends StatelessWidget {
  const EvolutionsSection({super.key, required this.evolutions});

  final List<PokemonEvolution> evolutions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Evoluciones', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (evolutions.isEmpty)
          const Text('No evoluciona')
        else
          for (final evolution in evolutions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.trending_up),
              title: Text('#${evolution.fromId} → #${evolution.toId}'),
              subtitle: Text(_triggerLabel(evolution)),
            ),
      ],
    );
  }
}

String _triggerLabel(PokemonEvolution evolution) {
  final level = evolution.minLevel;
  return switch (evolution.trigger) {
    'level-up' => level == null ? 'Por nivel' : 'Nivel $level',
    'use-item' => 'Usando un objeto',
    'trade' => 'Por intercambio',
    'happiness' => 'Por amistad',
    'time-of-day' => 'Según la hora',
    _ => evolution.trigger,
  };
}
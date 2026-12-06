import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';

/// Línea evolutiva con nombres y disparador (RF-DET-04).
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
              title: Text(
                '${_speciesLabel(evolution.fromName, evolution.fromId)} → '
                '${_speciesLabel(evolution.toName, evolution.toId)}',
              ),
              subtitle: Text(_triggerLabel(evolution)),
            ),
      ],
    );
  }
}

String _speciesLabel(String? name, int id) {
  if (name == null || name.trim().isEmpty) return '#$id';
  return _formatSlug(name);
}

String _triggerLabel(PokemonEvolution evolution) {
  final level = evolution.minLevel;
  final item = evolution.item;
  final hasItem = item != null && item.trim().isNotEmpty;

  return switch (evolution.trigger) {
    'level-up' => level == null ? 'Por nivel' : 'Nivel $level',
    'use-item' => hasItem ? 'Objeto: ${_formatSlug(item)}' : 'Usando un objeto',
    'trade' =>
      hasItem ? 'Intercambio (${_formatSlug(item)})' : 'Por intercambio',
    'happiness' => 'Por amistad',
    'time-of-day' => 'Según la hora',
    _ => _formatSlug(evolution.trigger),
  };
}

String _formatSlug(String raw) {
  return raw
      .split('-')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

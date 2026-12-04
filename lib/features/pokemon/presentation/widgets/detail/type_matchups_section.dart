import 'package:flutter/material.dart';

import '../pokemon_type_chip.dart';

/// Debilidades, resistencias e inmunidades agrupadas (RF-DET-06).
class TypeMatchupsSection extends StatelessWidget {
  const TypeMatchupsSection({super.key, required this.matchups});

  /// Tipo atacante → multiplicador de daño que recibe el Pokémon.
  final Map<String, double> matchups;

  static const _groups = <(double, String)>[
    (4, 'Muy débil (×4)'),
    (2, 'Débil (×2)'),
    (0.5, 'Resistente (×0.5)'),
    (0.25, 'Muy resistente (×0.25)'),
    (0, 'Inmune (×0)'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Daño por tipo', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (multiplier, label) in _groups)
          _MatchupRow(
            label: label,
            types: [
              for (final entry in matchups.entries)
                if (entry.value == multiplier) entry.key,
            ],
          ),
      ],
    );
  }
}

class _MatchupRow extends StatelessWidget {
  const _MatchupRow({required this.label, required this.types});

  final String label;
  final List<String> types;

  @override
  Widget build(BuildContext context) {
    if (types.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final type in types) PokemonTypeChip(type: type),
            ],
          ),
        ],
      ),
    );
  }
}
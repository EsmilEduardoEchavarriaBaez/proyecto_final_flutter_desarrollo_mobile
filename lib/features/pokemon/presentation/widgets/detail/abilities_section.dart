import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';

/// Habilidades con etiqueta «Oculta» cuando corresponde (RF-DET-03).
class AbilitiesSection extends StatelessWidget {
  const AbilitiesSection({super.key, required this.abilities});

  final List<PokemonAbility> abilities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Habilidades', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (abilities.isEmpty)
          const Text('Sin habilidades registradas.')
        else
          for (final ability in abilities)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        _capitalize(ability.name),
                        style: theme.textTheme.titleSmall,
                      ),
                      if (ability.isHidden) ...[
                        const SizedBox(width: 8),
                        const Chip(label: Text('Oculta')),
                      ],
                    ],
                  ),
                  if (ability.effectSummary != null)
                    Text(
                      ability.effectSummary!,
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';

/// Nombres en español de las estadísticas que envía PokeAPI.
const _statLabels = {
  'hp': 'HP',
  'attack': 'Ataque',
  'defense': 'Defensa',
  'special-attack': 'Ataque esp.',
  'special-defense': 'Defensa esp.',
  'speed': 'Velocidad',
};

/// Valor máximo de una estadística base; sirve para escalar las barras.
const _maxBaseStat = 255;

/// Estadísticas base con barra, valor, porcentaje y total (RF-DET-02).
class StatsSection extends StatelessWidget {
  const StatsSection({super.key, required this.stats, required this.total});

  final List<PokemonStat> stats;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final useStacked = MediaQuery.textScalerOf(context).scale(1) >= 1.4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Estadísticas base', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final stat in stats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: useStacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(_statLabels[stat.name] ?? stat.name),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${stat.baseValue} (${(stat.baseValue * 100 / _maxBaseStat).round()}%)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: stat.baseValue / _maxBaseStat,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(_statLabels[stat.name] ?? stat.name),
                      ),
                      SizedBox(width: 36, child: Text('${stat.baseValue}')),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: stat.baseValue / _maxBaseStat,
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '${(stat.baseValue * 100 / _maxBaseStat).round()}%',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
          ),
        const Divider(),
        Text('Total: $total', style: theme.textTheme.titleSmall),
      ],
    );
  }
}

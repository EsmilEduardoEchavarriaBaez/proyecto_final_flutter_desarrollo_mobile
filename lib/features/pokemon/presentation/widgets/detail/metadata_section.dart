import 'package:flutter/material.dart';

/// Altura, peso y grupos huevo (RF-DET-07).
class MetadataSection extends StatelessWidget {
  const MetadataSection({
    super.key,
    required this.heightM,
    required this.weightKg,
    required this.eggGroups,
  });

  final double heightM;
  final double weightKg;
  final List<String> eggGroups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Datos', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text('Altura: ${heightM.toStringAsFixed(1)} m'),
        Text('Peso: ${weightKg.toStringAsFixed(1)} kg'),
        Text(
          'Grupos huevo: '
              '${eggGroups.isEmpty ? '—' : eggGroups.join(', ')}',
        ),
      ],
    );
  }
}
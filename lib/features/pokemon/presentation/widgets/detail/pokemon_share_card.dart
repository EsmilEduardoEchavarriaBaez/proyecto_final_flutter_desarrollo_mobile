import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';
import '../pokemon_formatters.dart';
import '../pokemon_image.dart';
import '../pokemon_type_chip.dart';

/// Tarjeta infográfica de un Pokémon lista para capturarse como PNG
/// (`RF-COM-01`, `RF-DET-10`).
///
/// Adapta colores y superficies al tema activo de la aplicación (claro u
/// oscuro) y usa los colores de tipo del Pokémon para el marco degradado y el
/// pedestal luminoso central.
class PokemonShareCard extends StatelessWidget {
  const PokemonShareCard({
    super.key,
    required this.detail,
    required this.displayName,
    required this.displayTypes,
    required this.imageUrl,
    this.isShiny = false,
    this.isFavorite = false,
  });

  final PokemonDetail detail;
  final String displayName;
  final List<String> displayTypes;
  final String? imageUrl;
  final bool isShiny;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final primaryTypeColor = displayTypes.isNotEmpty
        ? pokemonTypeColor(displayTypes.first)
        : scheme.primary;
    final secondaryTypeColor = isShiny
        ? const Color(0xFFFFCA28)
        : displayTypes.length > 1
        ? pokemonTypeColor(displayTypes[1])
        : Color.lerp(primaryTypeColor, scheme.primary, 0.45)!;

    final cardBgTop = isDark
        ? Color.alphaBlend(
            primaryTypeColor.withValues(alpha: 0.16),
            const Color(0xFF14181F),
          )
        : Color.alphaBlend(
            primaryTypeColor.withValues(alpha: 0.12),
            scheme.surfaceContainerLowest,
          );
    final cardBgBottom = isDark
        ? const Color(0xFF101319)
        : scheme.surfaceContainerLow;
    final panelColor = isDark
        ? const Color(0xFF1B2029)
        : scheme.surfaceContainerLowest.withValues(alpha: 0.92);
    final panelBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : scheme.outlineVariant;

    final weaknesses = _extractWeaknesses(detail.typeMatchups);

    return Container(
      width: 360,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryTypeColor, secondaryTypeColor, primaryTypeColor],
        ),
      ),
      padding: const EdgeInsets.all(2.5),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21.5),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cardBgTop, cardBgBottom],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabecera: número, nombre y estrella (shiny / favorito).
            Row(
              children: [
                Text(
                  formatDexNumber(detail.pokemon.dexNumber),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Text(
                    displayName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      isShiny
                          ? Icons.auto_awesome
                          : isFavorite
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: (isShiny || isFavorite)
                          ? const Color(0xFFFFCA28)
                          : scheme.onSurfaceVariant.withValues(alpha: 0.5),
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
            if (displayTypes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final type in displayTypes) PokemonTypeChip(type: type),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Escenario central: pedestal luminoso + artwork oficial.
            SizedBox(
              height: 164,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    bottom: 8,
                    child: Container(
                      width: 170,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        gradient: RadialGradient(
                          colors: [
                            primaryTypeColor.withValues(
                              alpha: isDark ? 0.55 : 0.35,
                            ),
                            secondaryTypeColor.withValues(alpha: 0.08),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryTypeColor.withValues(alpha: 0.35),
                            blurRadius: 18,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  PokemonImage(imageUrl: imageUrl, size: 152),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3 KPIs: Altura, Peso, Total base.
            Row(
              children: [
                Expanded(
                  child: _KpiBox(
                    icon: Icons.height,
                    label: 'Altura',
                    value: '${detail.heightM.toStringAsFixed(1)} m',
                    background: panelColor,
                    borderColor: panelBorder,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KpiBox(
                    icon: Icons.scale_outlined,
                    label: 'Peso',
                    value: '${detail.weightKg.toStringAsFixed(1)} kg',
                    background: panelColor,
                    borderColor: panelBorder,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KpiBox(
                    icon: Icons.layers_outlined,
                    label: 'Total base',
                    value: '${detail.baseTotal}',
                    background: panelColor,
                    borderColor: panelBorder,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Panel de estadísticas base.
            Container(
              decoration: BoxDecoration(
                color: panelColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: panelBorder),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estadísticas base',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final stat in detail.stats) ...[
                    _StatBarRow(stat: stat),
                    const SizedBox(height: 5),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Ficha táctica compacta: habilidades + debilidades (x4 y x2).
            Container(
              decoration: BoxDecoration(
                color: panelColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: panelBorder),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ficha táctica compacta',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      children: [
                        const TextSpan(text: 'Habilidades: '),
                        TextSpan(
                          text: _formatAbilities(detail.abilities),
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (weaknesses.isEmpty)
                    Text(
                      'Debilidades: Ninguna',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Debilidades:',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        for (final item in weaknesses)
                          _WeaknessTag(
                            type: item.type,
                            multiplier: item.multiplier,
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Pie discreto.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.catching_pokemon,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  'Pokédex Offline-First',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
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

class _KpiBox extends StatelessWidget {
  const _KpiBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.borderColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBarRow extends StatelessWidget {
  const _StatBarRow({required this.stat});

  final PokemonStat stat;

  static const double _maxStat = 255;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (shortLabel, color) = _statMeta(stat.name);
    final ratio = (stat.baseValue / _maxStat).clamp(0.0, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            shortLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.2),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 30,
          child: Text(
            '${stat.baseValue}',
            textAlign: TextAlign.end,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _WeaknessTag extends StatelessWidget {
  const _WeaknessTag({required this.type, required this.multiplier});

  final String type;
  final double multiplier;

  @override
  Widget build(BuildContext context) {
    final color = pokemonTypeColor(type);
    final factor = multiplier >= 4 ? '×4' : '×2';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$factor ${pokemonTypeLabel(type)}',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
        ),
      ),
    );
  }
}

(String, Color) _statMeta(String name) => switch (name) {
  'hp' => ('HP', const Color(0xFFEF4444)),
  'attack' => ('ATK', const Color(0xFFF97316)),
  'defense' => ('DEF', const Color(0xFFEAB308)),
  'special-attack' => ('SPA', const Color(0xFF3B82F6)),
  'special-defense' => ('SPD', const Color(0xFF22C55E)),
  'speed' => ('SPE', const Color(0xFFEC4899)),
  _ => (name.toUpperCase(), const Color(0xFF94A3B8)),
};

String _formatAbilities(List<PokemonAbility> abilities) {
  if (abilities.isEmpty) return '—';
  return abilities
      .map((a) {
        final label = formatPokemonSlug(a.name);
        return a.isHidden ? '$label (Oculta)' : label;
      })
      .join(' / ');
}

List<({String type, double multiplier})> _extractWeaknesses(
  Map<String, double> matchups,
) {
  final list = [
    for (final entry in matchups.entries)
      if (entry.value >= 2) (type: entry.key, multiplier: entry.value),
  ];
  list.sort((a, b) {
    final byMult = b.multiplier.compareTo(a.multiplier);
    return byMult != 0 ? byMult : a.type.compareTo(b.type);
  });
  return list.take(5).toList();
}

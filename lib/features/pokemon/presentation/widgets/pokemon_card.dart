import 'package:flutter/material.dart';

import '../../domain/entities/pokemon.dart';
import '../pages/pokemon_detail_page.dart';
import 'favorite_button.dart';
import 'pokemon_image.dart';
import 'pokemon_type_chip.dart';

/// Tarjeta del catálogo: número, imagen, nombre y tipos de un Pokémon.
///
/// El fondo toma el color del primer tipo. Para los lectores de pantalla se
/// expone una sola etiqueta con todos los datos (RNF-ACC-01).
class PokemonCard extends StatelessWidget {
  const PokemonCard({super.key, required this.pokemon});

  final Pokemon pokemon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final name = _capitalize(pokemon.name);
    final typesText = pokemon.types.map(pokemonTypeLabel).join(' y ');

    final typeColor = pokemon.types.isEmpty
        ? Colors.grey
        : pokemonTypeColor(pokemon.types.first);
    final background = Color.alphaBlend(
      typeColor.withValues(alpha: 0.25),
      theme.colorScheme.surface,
    );

    return Semantics(
      container: true,
      button: true,
      label: '$name, número ${pokemon.dexNumber}, tipo $typesText',
      child: Card(
        color: background,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PokemonDetailPage(pokemon: pokemon),
                ),
              ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatDexNumber(pokemon.dexNumber),
                        textAlign: TextAlign.start,
                        style: textTheme.labelLarge,
                      ),
                    ),
                    FavoriteButton(pokemonId: pokemon.id),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: Hero(
                      tag: 'pokemon-${pokemon.id}',
                      child: PokemonImage(imageUrl: pokemon.imageUrl, size: 96),
                    ),
                  ),
                ),
                Text(
                  name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final type in pokemon.types) PokemonTypeChip(
                        type: type),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
/// `bulbasaur` → `Bulbasaur`
String _capitalize(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}

/// `25` → `#0025`
String _formatDexNumber(int number) {
  return '#${number.toString().padLeft(4, '0')}';
}

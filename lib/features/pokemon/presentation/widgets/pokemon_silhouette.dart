import 'package:flutter/material.dart';

import 'pokemon_image.dart';

/// Imagen del Pokémon en negro hasta que se revela (RF-TRV-01).
class PokemonSilhouette extends StatelessWidget {
  const PokemonSilhouette({
    super.key,
    required this.imageUrl,
    required this.revealed,
    this.size = 220,
  });

  final String? imageUrl;
  final bool revealed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = PokemonImage(imageUrl: imageUrl, size: size);

    return Semantics(
      label: revealed ? 'Pokémon revelado' : 'Silueta oculta',
      child: revealed
          ? image
          : ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Colors.black,
          BlendMode.srcIn,
        ),
        child: image,
      ),
    );
  }
}
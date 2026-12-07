import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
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
    final l10n = context.l10n;
    final silhouetteColor = Theme.of(context).colorScheme.onSurface;
    final image = PokemonImage(imageUrl: imageUrl, size: size);

    return Semantics(
      label: revealed ? l10n.silhouetteRevealed : l10n.silhouetteHidden,
      child: revealed
          ? image
          : ColorFiltered(
              colorFilter: ColorFilter.mode(silhouetteColor, BlendMode.srcIn),
              child: image,
            ),
    );
  }
}

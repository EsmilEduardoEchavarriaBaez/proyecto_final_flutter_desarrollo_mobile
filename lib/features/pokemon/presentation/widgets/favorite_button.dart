import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pokemon_dependencies.dart';
import '../providers/favorites_provider.dart';

/// Corazón que se marca o desmarca con animación (RF-COM-03).
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite =
        ref.watch(favoriteIdsProvider).value?.contains(pokemonId) ?? false;

    return IconButton(
      tooltip: isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      onPressed: () => ref.read(favoriteRepositoryProvider).toggle(pokemonId),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(isFavorite),
          color: isFavorite ? Colors.red : null,
        ),
      ),
    );
  }
}

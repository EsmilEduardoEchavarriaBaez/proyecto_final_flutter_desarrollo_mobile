import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/favorites_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/pokemon_card.dart';

/// Pestaña de favoritos: los Pokémon marcados, leídos de la base local.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: favorites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const CatalogMessage(
          icon: Icons.error_outline,
          title: 'No se pudieron leer los favoritos',
          message: 'Inténtalo de nuevo más tarde.',
        ),
        data: (items) {
          if (items.isEmpty) {
            return const CatalogMessage(
              icon: Icons.favorite_border,
              title: 'Aún no tienes favoritos',
              message: 'Toca el corazón de un Pokémon para guardarlo aquí.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 180,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 210,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) =>
                PokemonCard(key: ValueKey(items[index].id), pokemon: items[index]),
          );
        },
      ),
    );
  }
}
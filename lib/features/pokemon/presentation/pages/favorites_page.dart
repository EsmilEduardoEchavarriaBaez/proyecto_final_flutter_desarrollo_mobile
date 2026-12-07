import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../connectivity/presentation/widgets/connectivity_indicator.dart';
import '../../../settings/presentation/widgets/settings_action_button.dart';
import '../providers/favorites_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/pokemon_card.dart';

/// Pestaña de favoritos: los Pokémon marcados, leídos de la base local.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key, this.onGoToCatalog});

  /// Lleva a la pestaña del catálogo desde el estado vacío (PA-15).
  final VoidCallback? onGoToCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoritos'),
        actions: const [ConnectivityIndicator(), SettingsActionButton()],
      ),
      body: Column(
        children: [
          const LocalDataStatusBanner(),
          Expanded(
            child: favorites.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const CatalogMessage(
                icon: Icons.error_outline,
                title: 'No se pudieron leer los favoritos',
                message: 'Inténtalo de nuevo más tarde.',
              ),
              data: (items) {
                if (items.isEmpty) {
                  return _EmptyFavorites(onGoToCatalog: onGoToCatalog);
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent:
                        210 *
                        MediaQuery.textScalerOf(
                          context,
                        ).scale(1).clamp(1.0, 2.0).toDouble(),
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) => PokemonCard(
                    key: ValueKey(items[index].id),
                    pokemon: items[index],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites({this.onGoToCatalog});

  final VoidCallback? onGoToCatalog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Aún no tienes favoritos',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Toca el corazón de un Pokémon para guardarlo aquí.',
              textAlign: TextAlign.center,
            ),
            if (onGoToCatalog != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onGoToCatalog,
                icon: const Icon(Icons.catching_pokemon),
                label: const Text('Ver catálogo'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

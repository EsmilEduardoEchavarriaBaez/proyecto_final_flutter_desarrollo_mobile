import 'package:flutter/material.dart';

import '../features/pokemon/presentation/pages/favorites_page.dart';
import '../features/pokemon/presentation/pages/pokemon_list_page.dart';
import '../features/pokemon/presentation/pages/trivia_page.dart';
import '../l10n/l10n.dart';

/// Contenedor principal con la barra de navegación inferior de 3 pestañas:
/// Favoritos · Catálogo (centro, inicial) · Trivia.
///
/// Cada pestaña conserva su estado gracias a [IndexedStack].
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _catalogIndex = 1;

  int _index = _catalogIndex;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HeroMode(
            enabled: _index == 0,
            child: FavoritesPage(onGoToCatalog: () => _goTo(_catalogIndex)),
          ),
          HeroMode(
            enabled: _index == _catalogIndex,
            child: const PokemonListPage(),
          ),
          HeroMode(
            enabled: _index == 2,
            child: TriviaPage(onGoToCatalog: () => _goTo(_catalogIndex)),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.favorite_border),
            selectedIcon: const Icon(Icons.favorite),
            label: l10n.navFavorites,
          ),
          NavigationDestination(
            icon: const Icon(Icons.catching_pokemon_outlined),
            selectedIcon: const Icon(Icons.catching_pokemon),
            label: l10n.navCatalog,
          ),
          NavigationDestination(
            icon: const Icon(Icons.quiz_outlined),
            selectedIcon: const Icon(Icons.quiz),
            label: l10n.navTrivia,
          ),
        ],
      ),
    );
  }
}

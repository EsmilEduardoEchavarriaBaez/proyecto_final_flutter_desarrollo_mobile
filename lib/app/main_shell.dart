import 'package:flutter/material.dart';

import '../features/pokemon/presentation/pages/favorites_page.dart';
import '../features/pokemon/presentation/pages/pokemon_list_page.dart';
import '../features/pokemon/presentation/pages/trivia_page.dart';


/// Contenedor principal con la barra de navegación inferior.
///
/// Cada pestaña conserva su estado gracias a [IndexedStack].
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          PokemonListPage(),
          FavoritesPage(),
          TriviaPage(),
          _Pendiente(titulo: 'Ajustes'),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.catching_pokemon_outlined),
            selectedIcon: Icon(Icons.catching_pokemon),
            label: 'Catálogo',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz),
            label: 'Trivia',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}

/// Marcador temporal para las pestañas que aún no están construidas.
class _Pendiente extends StatelessWidget {
  const _Pendiente({required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(titulo));
  }
}
import 'package:flutter/material.dart';

import '../features/connectivity/presentation/widgets/connectivity_indicator.dart';
import '../features/pokemon/presentation/pages/pokemon_list_page.dart';

/// Widget raíz: configura el tema y la pantalla inicial.
class PokedexApp extends StatelessWidget {
  const PokedexApp({super.key});

  static const Color _pokedexRed = Color(0xFFE3350D);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokédex',
      debugShowCheckedModeBanner: false,

      /// Widget raíz: configura el tema y la pantalla inicial.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _pokedexRed),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _pokedexRed,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      // `builder` envuelve al navegador de pantallas: lo que se coloca aquí
      // queda visible en toda la app. Por eso el indicador de conectividad
      // es global y no hay que repetirlo en cada pantalla.
      builder: (context, child) => Scaffold(
        body: child,
        bottomNavigationBar: const ConnectivityIndicator(),
      ),
      home: const PokemonListPage(),
    );
  }
}

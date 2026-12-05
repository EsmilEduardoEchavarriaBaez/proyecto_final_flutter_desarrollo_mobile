import 'package:flutter/material.dart';

import '../features/connectivity/presentation/widgets/connectivity_indicator.dart';
import 'main_shell.dart';

/// Widget raíz: configura el tema y la pantalla inicial.
class PokedexApp extends StatelessWidget {
  const PokedexApp({super.key});

  static const Color _pokedexRed = Color(0xFFE3350D);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokédex',
      debugShowCheckedModeBanner: false,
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
      // El indicador se muestra arriba de todas las pantallas, incluida la
      // barra inferior, para que sea visible siempre (IND-01).
      builder: (context, child) => Column(
        children: [
          Expanded(child: child ?? const SizedBox.shrink()),
          const ConnectivityIndicator(),
        ],
      ),
      home: const MainShell(),
    );
  }
}
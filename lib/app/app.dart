import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pokemon/presentation/providers/sync_lifecycle_provider.dart';
import '../l10n/l10n.dart';
import 'app_settings_provider.dart';
import 'main_shell.dart';

/// Widget raíz: configura el tema, el idioma y la pantalla inicial.
class PokedexApp extends ConsumerWidget {
  const PokedexApp({super.key});

  static const Color _pokedexRed = Color(0xFFE3350D);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncLifecycleProvider);
    final settings = ref.watch(appSettingsProvider);

    return MaterialApp(
      title: 'Pokédex',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: settings.locale,
      theme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: _pokedexRed,
              brightness: Brightness.light,
            ).copyWith(
              surface: const Color(0xFFF4F4F4),
              onSurface: const Color(0xFF000000),
              onSurfaceVariant: const Color(0xFF757575),
              surfaceContainerLowest: const Color(0xFFFFFFFF),
              surfaceContainerLow: const Color(0xFFFFFFFF),
              surfaceContainer: const Color(0xFFFFFFFF),
              surfaceContainerHigh: const Color(0xFFF0F0F0),
              surfaceContainerHighest: const Color(0xFFE8E8E8),
              outline: const Color(0xFFC8C8C8),
              outlineVariant: const Color(0xFFE5E5E5),
            ),
        scaffoldBackgroundColor: const Color(0xFFF4F4F4),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F4F4),
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          indicatorColor: Color(0xFFFFDAD4),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: _pokedexRed,
              brightness: Brightness.dark,
            ).copyWith(
              surface: const Color(0xFF000000),
              onSurface: const Color(0xFFFFFFFF),
              onSurfaceVariant: const Color(0xFF9E9E9E),
              surfaceContainerLowest: const Color(0xFF000000),
              surfaceContainerLow: const Color(0xFF121212),
              surfaceContainer: const Color(0xFF171717),
              surfaceContainerHigh: const Color(0xFF1F1F1F),
              surfaceContainerHighest: const Color(0xFF282828),
              secondaryContainer: const Color(0xFF262626),
              onSecondaryContainer: const Color(0xFFFFFFFF),
              outline: const Color(0xFF3A3A3C),
              outlineVariant: const Color(0xFF262626),
            ),
        scaffoldBackgroundColor: const Color(0xFF000000),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF000000),
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFF0E0E0E),
          surfaceTintColor: Colors.transparent,
          indicatorColor: Color(0xFF262626),
        ),
      ),
      themeMode: settings.themeMode,
      home: const MainShell(),
    );
  }
}

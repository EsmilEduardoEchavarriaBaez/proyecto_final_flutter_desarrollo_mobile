import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/trivia_page.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/l10n/l10n.dart';

import '../../../helpers/fake_api_health_checker.dart';
import '../../../helpers/fake_connectivity_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/fake_sync_repository.dart';

void main() {
  List<Pokemon> sampleCatalog(int count) => List.generate(
    count,
    (i) => Pokemon(
      id: i + 1,
      dexNumber: i + 1,
      name: 'pokemon-${i + 1}',
      types: const ['normal'],
    ),
  );

  Widget wrapTrivia({
    required Locale locale,
    TextScaler textScaler = TextScaler.noScaling,
    List<Pokemon>? stored,
    VoidCallback? onGoToCatalog,
  }) {
    return ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWithValue(
          FakePokemonRepository(stored: stored ?? sampleCatalog(20)),
        ),
        connectivityRepositoryProvider.overrideWithValue(
          FakeConnectivityRepository(),
        ),
        apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
        syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: textScaler),
          child: TriviaPage(onGoToCatalog: onGoToCatalog),
        ),
      ),
    );
  }

  testWidgets('muestra la trivia en español (RF-TRV-06)', (tester) async {
    await tester.pumpWidget(wrapTrivia(locale: const Locale('es')));

    expect(find.text('¿Quién es ese Pokémon?'), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
    expect(find.text('Ver ranking'), findsOneWidget);
  });

  testWidgets('muestra la trivia en inglés (RF-TRV-06)', (tester) async {
    await tester.pumpWidget(wrapTrivia(locale: const Locale('en')));

    expect(find.text("Who's that Pokémon?"), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('View ranking'), findsOneWidget);
  });

  testWidgets('trivia soporta texto al 200 % sin desbordarse', (tester) async {
    await tester.pumpWidget(
      wrapTrivia(
        locale: const Locale('es'),
        textScaler: const TextScaler.linear(2.0),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('¿Quién es ese Pokémon?'), findsOneWidget);
  });

  testWidgets(
    'sin datos locales muestra estado vacío con acción sugerida (PA-15)',
    (tester) async {
      var navigatedToCatalog = false;
      await tester.pumpWidget(
        wrapTrivia(
          locale: const Locale('es'),
          stored: const [],
          onGoToCatalog: () => navigatedToCatalog = true,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Aún no hay suficientes Pokémon'), findsOneWidget);
      expect(find.text('Catálogo'), findsOneWidget);

      await tester.tap(find.text('Catálogo'));
      expect(navigatedToCatalog, isTrue);
    },
  );
}

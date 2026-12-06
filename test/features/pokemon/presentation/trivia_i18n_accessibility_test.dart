import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/pages/trivia_page.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/l10n/l10n.dart';

import '../../../helpers/fake_api_health_checker.dart';
import '../../../helpers/fake_connectivity_repository.dart';
import '../../../helpers/fake_pokemon_repository.dart';
import '../../../helpers/fake_sync_repository.dart';

void main() {
  Widget wrapTrivia({
    required Locale locale,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    return ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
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
          child: const TriviaPage(),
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
}

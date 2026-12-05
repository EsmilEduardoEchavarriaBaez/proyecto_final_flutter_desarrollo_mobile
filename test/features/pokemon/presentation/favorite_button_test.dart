import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/widgets/favorite_button.dart';

import '../../../helpers/fake_favorite_repository.dart';

void main() {
  testWidgets('al pulsar el corazón el Pokémon pasa a favorito', (
      tester,
      ) async {
    final repository = FakeFavoriteRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favoriteRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: Scaffold(body: FavoriteButton(pokemonId: 1)),
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });
}
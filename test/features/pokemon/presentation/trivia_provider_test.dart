import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/providers/trivia_provider.dart';

import '../../../helpers/fake_pokemon_repository.dart';

List<Pokemon> _pool(int count) => [
  for (var i = 1; i <= count; i++)
    Pokemon(id: i, dexNumber: i, name: 'pokemon-$i', types: const ['normal']),
];

ProviderContainer _container(int count) {
  return ProviderContainer.test(
    overrides: [
      pokemonRepositoryProvider.overrideWithValue(
        FakePokemonRepository(stored: _pool(count)),
      ),
    ],
  );
}

void main() {
  test('con menos de 20 Pokémon muestra el aviso', () async {
    final container = _container(19);

    await container.read(triviaProvider.notifier).start();

    expect(
      container.read(triviaProvider).phase,
      TriviaPhase.notEnough,
    );
  });

  test('con 20 Pokémon empieza en la primera pregunta', () async {
    final container = _container(20);

    await container.read(triviaProvider.notifier).start();
    final state = container.read(triviaProvider);

    expect(state.phase, TriviaPhase.playing);
    expect(state.questionNumber, 1);
    expect(state.question, isNotNull);
    expect(state.revealed, isFalse);
  });

  test('responder muestra la respuesta y guarda la elección', () async {
    final container = _container(20);
    final notifier = container.read(triviaProvider.notifier);

    await notifier.start();
    final question = container.read(triviaProvider).question!;
    notifier.answer(question.options.first);

    final state = container.read(triviaProvider);
    expect(state.revealed, isTrue);
    expect(state.selected, question.options.first);
  });

  test('no acepta una segunda respuesta a la misma pregunta', () async {
    final container = _container(20);
    final notifier = container.read(triviaProvider.notifier);

    await notifier.start();
    final options = container.read(triviaProvider).question!.options;
    notifier.answer(options.first);
    notifier.answer(options.last);

    expect(container.read(triviaProvider).selected, options.first);
  });
}
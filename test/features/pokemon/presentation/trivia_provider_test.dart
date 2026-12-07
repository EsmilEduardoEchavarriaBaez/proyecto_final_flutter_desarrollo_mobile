import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/trivia.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/trivia_repository.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/trivia/trivia_scoring.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/presentation/providers/trivia_provider.dart';

import '../../../helpers/fake_sync_repository.dart';

class _FakePokemonRepository implements PokemonRepository {
  _FakePokemonRepository(this.items);

  final List<Pokemon> items;

  @override
  Stream<List<Pokemon>> watchPokemon(PokemonFilter filter) =>
      Stream.value(items);

  @override
  Stream<PokemonDetail?> watchDetail(int id) => Stream.value(null);

  @override
  Future<void> syncCatalog({bool force = false}) async {}

  @override
  Future<int> verifyCatalogIntegrity() async => 0;

  @override
  Future<bool> verifyPokemonIntegrity(int id) async => false;

  @override
  Future<int> countLocal() async => items.length;
}

class _FakeTriviaRepository implements TriviaRepository {
  final saved = <TriviaResult>[];
  final unlocked = <AchievementKind>[];
  bool failOnSave = false;

  @override
  Stream<List<TriviaResult>> watchRanking({int limit = 10}) =>
      Stream.value(saved);

  @override
  Stream<List<Achievement>> watchAchievements() => Stream.value([
    for (final kind in unlocked)
      Achievement(kind: kind, unlockedAt: DateTime(2026)),
  ]);

  @override
  Future<void> saveResult(TriviaResult result) async {
    if (failOnSave) throw StateError('error al guardar');
    saved.add(result);
  }

  @override
  Future<void> unlock(AchievementKind kind) async => unlocked.add(kind);
}

List<Pokemon> _catalog(int count) => List.generate(
  count,
  (i) => Pokemon(
    id: i + 1,
    dexNumber: i + 1,
    name: 'pokemon$i',
    types: const ['normal'],
  ),
);

ProviderContainer _container(List<Pokemon> items, TriviaRepository trivia) {
  return ProviderContainer(
    overrides: [
      pokemonRepositoryProvider.overrideWithValue(
        _FakePokemonRepository(items),
      ),
      triviaRepositoryProvider.overrideWithValue(trivia),
      syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
      triviaRandomProvider.overrideWithValue(Random(1)),
    ],
  );
}

void main() {
  testWidgets('con menos de 20 Pokémon muestra estado insuficiente', (
    tester,
  ) async {
    final container = _container(_catalog(5), _FakeTriviaRepository());
    addTearDown(container.dispose);

    final future = container.read(triviaProvider.notifier).start();
    await tester.pump();
    await future;

    final state = container.read(triviaProvider);
    expect(state.phase, TriviaPhase.insufficient);
    expect(state.localCount, 5);
  });

  testWidgets('responder correctamente suma puntos y avanza', (tester) async {
    final container = _container(_catalog(20), _FakeTriviaRepository());
    addTearDown(container.dispose);
    final notifier = container.read(triviaProvider.notifier);

    final future = notifier.start();
    await tester.pump();
    await future;

    notifier.answer(container.read(triviaProvider).question!.answer);

    var state = container.read(triviaProvider);
    expect(state.wasCorrect, isTrue);
    expect(state.correctAnswers, 1);
    expect(state.score, greaterThanOrEqualTo(TriviaScoring.basePoints));

    await tester.pump(triviaFeedbackDelay + const Duration(milliseconds: 100));

    state = container.read(triviaProvider);
    expect(state.questionNumber, 2);
    expect(state.isAnswered, isFalse);

    container.dispose();
  });

  testWidgets('sin responder, el tiempo cuenta como fallo', (tester) async {
    final container = _container(_catalog(20), _FakeTriviaRepository());
    addTearDown(container.dispose);

    final future = container.read(triviaProvider.notifier).start();
    await tester.pump();
    await future;

    await tester.pump(TriviaScoring.timePerQuestion);

    final state = container.read(triviaProvider);
    expect(state.wasCorrect, isFalse);
    expect(state.selected, isNull);

    container.dispose();
  });

  testWidgets('una partida completa guarda el resultado y los logros', (
    tester,
  ) async {
    final trivia = _FakeTriviaRepository();
    final container = _container(_catalog(20), trivia);
    addTearDown(container.dispose);
    final notifier = container.read(triviaProvider.notifier);

    final future = notifier.start();
    await tester.pump();
    await future;

    for (var i = 0; i < triviaQuestionCount; i++) {
      notifier.answer(container.read(triviaProvider).question!.answer);
      await tester.pump(
        triviaFeedbackDelay + const Duration(milliseconds: 100),
      );
    }
    await tester.pump();

    final state = container.read(triviaProvider);
    expect(state.phase, TriviaPhase.finished);
    expect(state.correctAnswers, triviaQuestionCount);
    expect(trivia.saved, hasLength(1));
    expect(
      trivia.unlocked,
      containsAll([AchievementKind.firstGame, AchievementKind.perfectGame]),
    );
  });

  testWidgets('si el guardado falla, la partida muestra el resultado', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        pokemonRepositoryProvider.overrideWithValue(
          _FakePokemonRepository(_catalog(20)),
        ),
        triviaRepositoryProvider.overrideWithValue(
          _FakeTriviaRepository()..failOnSave = true,
        ),
        syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        triviaRandomProvider.overrideWithValue(Random(1)),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(triviaProvider.notifier);

    final future = notifier.start();
    await tester.pump();
    await future;

    for (var i = 0; i < triviaQuestionCount; i++) {
      notifier.answer(container.read(triviaProvider).question!.answer);
      await tester.pump(
        triviaFeedbackDelay + const Duration(milliseconds: 100),
      );
    }
    await tester.pump();

    final state = container.read(triviaProvider);
    expect(state.phase, TriviaPhase.finished);
    expect(state.saveFailed, isTrue);
  });

  testWidgets('no vuelve a desbloquear logros que ya estaban obtenidos', (
    tester,
  ) async {
    final trivia = _FakeTriviaRepository()
      ..unlocked.add(AchievementKind.firstGame);
    final container = _container(_catalog(20), trivia);
    addTearDown(container.dispose);
    final notifier = container.read(triviaProvider.notifier);

    final future = notifier.start();
    await tester.pump();
    await future;

    for (var i = 0; i < triviaQuestionCount; i++) {
      notifier.answer(container.read(triviaProvider).question!.answer);
      await tester.pump(
        triviaFeedbackDelay + const Duration(milliseconds: 100),
      );
    }
    await tester.pump();

    final state = container.read(triviaProvider);
    expect(state.unlocked, isNot(contains(AchievementKind.firstGame)));
    expect(state.unlocked, contains(AchievementKind.perfectGame));
  });

  testWidgets(
    'permite elegir 5 preguntas y guarda el resultado en el ranking',
    (tester) async {
      final trivia = _FakeTriviaRepository();
      final container = _container(_catalog(20), trivia);
      addTearDown(container.dispose);
      final notifier = container.read(triviaProvider.notifier);

      notifier.setQuestionCount(5);
      expect(container.read(triviaProvider).totalQuestions, 5);

      final future = notifier.start();
      await tester.pump();
      await future;

      for (var i = 0; i < 5; i++) {
        notifier.answer(container.read(triviaProvider).question!.answer);
        await tester.pump(
          triviaFeedbackDelay + const Duration(milliseconds: 100),
        );
      }
      await tester.pump();

      expect(container.read(triviaProvider).phase, TriviaPhase.finished);
      expect(trivia.saved, hasLength(1));
      expect(trivia.saved.single.totalQuestions, 5);
      expect(trivia.saved.single.correctAnswers, 5);
    },
  );
}

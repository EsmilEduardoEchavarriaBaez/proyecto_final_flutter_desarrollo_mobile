import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/trivia/trivia_game.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/trivia/trivia_scoring.dart';


List<Pokemon> _pool(int count) => [
  for (var i = 1; i <= count; i++)
    Pokemon(id: i, dexNumber: i, name: 'pokemon-$i', types: const ['normal']),
];

void main() {
  test('con menos de 20 Pokémon no inicia la partida', () {
    final game = TriviaGame.start(
      pokemon: _pool(19),
      questionCount: 5,
      random: Random(1),
    );
    expect(game, isNull);
  });

  test('con 20 Pokémon inicia la partida con 5 o 10 preguntas', () {
    final five = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 5,
      random: Random(1),
    );
    final ten = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 10,
      random: Random(1),
    );
    expect(five!.totalQuestions, 5);
    expect(ten!.totalQuestions, 10);
  });

  test('cada pregunta tiene 4 opciones distintas incluida la correcta', () {
    final game = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 10,
      random: Random(2),
    )!;
    for (final q in game.questions) {
      expect(q.options, hasLength(4));
      expect(q.options.map((p) => p.id).toSet(), hasLength(4));
      expect(q.options, contains(q.answer));
    }
  });

  test('acertar suma puntos, racha y respuestas correctas', () {
    final game = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 5,
      random: Random(3),
    )!;

    final points = game.answer(
      choice: game.current.answer,
      elapsed: Duration.zero,
    );

    expect(points, TriviaScoring.basePoints + TriviaScoring.maxBonusPoints);
    expect(game.correctAnswers, 1);
    expect(game.currentStreak, 1);
    expect(game.index, 1);
  });

  test('fallar rompe la racha pero conserva la mejor', () {
    final game = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 5,
      random: Random(4),
    )!;

    game.answer(choice: game.current.answer, elapsed: Duration.zero);
    game.answer(choice: game.current.answer, elapsed: Duration.zero);
    final wrong = game.current.options.firstWhere(
          (p) => p.id != game.current.answer.id,
    );
    game.answer(choice: wrong, elapsed: Duration.zero);

    expect(game.currentStreak, 0);
    expect(game.longestStreak, 2);
  });

  test('el tiempo agotado cuenta como fallo y avanza', () {
    final game = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 5,
      random: Random(5),
    )!;

    game.timeout();

    expect(game.index, 1);
    expect(game.correctAnswers, 0);
    expect(game.score, 0);
  });

  test('al terminar todas las preguntas la partida finaliza', () {
    final game = TriviaGame.start(
      pokemon: _pool(20),
      questionCount: 5,
      random: Random(6),
    )!;
    for (var i = 0; i < 5; i++) {
      game.timeout();
    }
    expect(game.isFinished, isTrue);
  });
}
import 'dart:math';

import '../entities/pokemon.dart';
import 'trivia_scoring.dart';

/// Una pregunta: la silueta de un Pokémon y cuatro nombres posibles.
class TriviaQuestion {
  const TriviaQuestion({required this.answer, required this.options});

  /// Pokémon correcto.
  final Pokemon answer;

  /// Cuatro opciones, incluida la correcta, en orden aleatorio.
  final List<Pokemon> options;
}

/// Estado de una partida de trivia (RF-TRV-01, RF-TRV-02, RF-TRV-05).
///
/// Dart puro: no sabe de widgets ni de la base de datos. La pantalla le
/// pasa los Pokémon locales y decide cuándo responder.
class TriviaGame {
  /// Mínimo de Pokémon locales para poder jugar (RF-TRV-05).
  static const int minimumPokemon = 20;

  /// Cuatro opciones por pregunta: una correcta y tres distractores.
  static const int optionsPerQuestion = 4;

  TriviaGame._(this.questions);

  final List<TriviaQuestion> questions;

  int _index = 0;
  int score = 0;
  int correctAnswers = 0;
  int currentStreak = 0;
  int longestStreak = 0;

  /// Índice de la pregunta actual.
  int get index => _index;

  int get totalQuestions => questions.length;

  bool get isFinished => _index >= questions.length;

  TriviaQuestion get current => questions[_index];

  /// Devuelve `null` si hay menos de [minimumPokemon] Pokémon: en ese caso la
  /// pantalla muestra el mensaje explicativo y no inicia la partida.
  static TriviaGame? start({
    required List<Pokemon> pokemon,
    required int questionCount,
    Random? random,
  }) {
    if (pokemon.length < minimumPokemon) return null;
    final rng = random ?? Random();

    final shuffled = List.of(pokemon)..shuffle(rng);
    final picked = shuffled.take(questionCount).toList();

    final questions = [
      for (final answer in picked)
        _buildQuestion(answer, pokemon, rng),
    ];
    return TriviaGame._(questions);
  }

  static TriviaQuestion _buildQuestion(
      Pokemon answer,
      List<Pokemon> pool,
      Random rng,
      ) {
    final distractors = (List.of(pool)..remove(answer))..shuffle(rng);
    final options = [answer, ...distractors.take(optionsPerQuestion - 1)]
      ..shuffle(rng);
    return TriviaQuestion(answer: answer, options: options);
  }

  /// Registra la respuesta a la pregunta actual y avanza a la siguiente.
  /// Devuelve los puntos ganados.
  int answer({required Pokemon choice, required Duration elapsed}) {
    if (isFinished) return 0;
    final correct = choice.id == current.answer.id;

    final points = TriviaScoring.pointsFor(correct: correct, elapsed: elapsed);
    score += points;

    if (correct) {
      correctAnswers++;
      currentStreak++;
      if (currentStreak > longestStreak) longestStreak = currentStreak;
    } else {
      currentStreak = 0;
    }

    _index++;
    return points;
  }

  /// Se llama cuando se acaba el tiempo de una pregunta: cuenta como fallo.
  void timeout() {
    if (isFinished) return;
    currentStreak = 0;
    _index++;
  }
}
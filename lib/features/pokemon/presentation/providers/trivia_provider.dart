import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/trivia/trivia_game.dart';
import '../../domain/trivia/trivia_scoring.dart';
import '../../pokemon_dependencies.dart';

/// Fases de la trivia: elegir preguntas, jugar, terminar o no tener datos.
enum TriviaPhase { setup, notEnough, playing, finished }

/// Estado de la trivia. Es inmutable: cada cambio crea un estado nuevo.
class TriviaState {
  const TriviaState({
    this.phase = TriviaPhase.setup,
    this.questionCount = 5,
    this.available = 0,
    this.game,
    this.question,
    this.questionNumber = 0,
    this.secondsLeft = 15,
    this.selected,
    this.revealed = false,
  });

  final TriviaPhase phase;

  /// Preguntas elegidas por el jugador (5 o 10).
  final int questionCount;

  /// Pokémon locales disponibles al empezar, para el mensaje de «pocos datos».
  final int available;

  final TriviaGame? game;

  /// Pregunta visible. Se guarda aparte porque `game` ya avanza al responder.
  final TriviaQuestion? question;

  /// Número de la pregunta visible, empezando en 1.
  final int questionNumber;

  final int secondsLeft;

  /// Opción que eligió el jugador; `null` si se acabó el tiempo.
  final Pokemon? selected;

  /// `true` cuando ya se muestra la respuesta correcta.
  final bool revealed;

  TriviaState copyWith({
    TriviaPhase? phase,
    int? questionCount,
    int? available,
    TriviaGame? game,
    TriviaQuestion? question,
    int? questionNumber,
    int? secondsLeft,
    Pokemon? selected,
    bool? revealed,
    bool clearQuestion = false,
    bool clearSelected = false,
  }) {
    return TriviaState(
      phase: phase ?? this.phase,
      questionCount: questionCount ?? this.questionCount,
      available: available ?? this.available,
      game: game ?? this.game,
      question: clearQuestion ? null : (question ?? this.question),
      questionNumber: questionNumber ?? this.questionNumber,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      selected: clearSelected ? null : (selected ?? this.selected),
      revealed: revealed ?? this.revealed,
    );
  }
}

/// Controla la partida: temporizador, respuestas y paso entre preguntas.
class TriviaNotifier extends Notifier<TriviaState> {
  /// Tiempo que se muestra la respuesta antes de pasar a la siguiente.
  static const Duration _revealTime = Duration(milliseconds: 1500);

  Timer? _timer;

  @override
  TriviaState build() {
    ref.onDispose(() => _timer?.cancel());
    return const TriviaState();
  }

  void setQuestionCount(int count) {
    state = state.copyWith(questionCount: count);
  }

  /// Lee los Pokémon locales y empieza la partida, o muestra el aviso si
  /// hay menos de [TriviaGame.minimumPokemon].
  Future<void> start() async {
    final pool = await ref
        .read(pokemonRepositoryProvider)
        .watchPokemon(const PokemonFilter())
        .first;

    final game = TriviaGame.start(
      pokemon: pool,
      questionCount: state.questionCount,
    );

    if (game == null) {
      state = TriviaState(
        phase: TriviaPhase.notEnough,
        questionCount: state.questionCount,
        available: pool.length,
      );
      return;
    }

    state = TriviaState(
      phase: TriviaPhase.playing,
      questionCount: state.questionCount,
      available: pool.length,
      game: game,
      question: game.current,
      questionNumber: 1,
      secondsLeft: TriviaScoring.timePerQuestion.inSeconds,
    );
    _startTimer();
  }

  /// El jugador toca una opción. Solo se acepta una respuesta por pregunta.
  void answer(Pokemon choice) {
    final game = state.game;
    if (game == null || state.revealed || state.phase != TriviaPhase.playing) {
      return;
    }

    _timer?.cancel();
    final elapsed =
        TriviaScoring.timePerQuestion - Duration(seconds: state.secondsLeft);
    game.answer(choice: choice, elapsed: elapsed);

    state = state.copyWith(selected: choice, revealed: true);
    _scheduleNext();
  }

  /// Vuelve al inicio para jugar otra partida.
  void reset() {
    _timer?.cancel();
    state = TriviaState(questionCount: state.questionCount);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final left = state.secondsLeft - 1;
    if (left > 0) {
      state = state.copyWith(secondsLeft: left);
      return;
    }

    // Se acabó el tiempo: cuenta como fallo y muestra la respuesta.
    _timer?.cancel();
    state.game?.timeout();
    state = state.copyWith(secondsLeft: 0, revealed: true);
    _scheduleNext();
  }

  void _scheduleNext() {
    _timer?.cancel();
    _timer = Timer(_revealTime, _advance);
  }

  void _advance() {
    final game = state.game;
    if (game == null) return;

    if (game.isFinished) {
      _timer?.cancel();
      state = state.copyWith(
        phase: TriviaPhase.finished,
        clearQuestion: true,
        clearSelected: true,
      );
      return;
    }

    state = state.copyWith(
      question: game.current,
      questionNumber: game.index + 1,
      secondsLeft: TriviaScoring.timePerQuestion.inSeconds,
      clearSelected: true,
      revealed: false,
    );
    _startTimer();
  }
}

final triviaProvider = NotifierProvider<TriviaNotifier, TriviaState>(
  TriviaNotifier.new,
);
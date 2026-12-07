import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/cache/pokemon_image_cache.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/entities/sync_status.dart';
import '../../domain/entities/trivia.dart';
import '../../domain/trivia/trivia_game.dart';
import '../../domain/trivia/trivia_scoring.dart';
import '../../pokemon_dependencies.dart';
import 'service_status_provider.dart';

/// Generador aleatorio. En pruebas se reemplaza por uno con semilla fija.
final triviaRandomProvider = Provider<Random>((ref) => Random());

const int triviaQuestionCount = 10;
const List<int> triviaQuestionOptions = [5, 10];

/// Pausa para mostrar la respuesta antes de pasar a la siguiente pregunta.
const Duration triviaFeedbackDelay = Duration(milliseconds: 1500);

enum TriviaPhase { idle, insufficient, playing, finished }

class TriviaState {
  const TriviaState({
    this.phase = TriviaPhase.idle,
    this.question,
    this.questionNumber = 0,
    this.totalQuestions = triviaQuestionCount,
    this.score = 0,
    this.correctAnswers = 0,
    this.secondsLeft = 0,
    this.selected,
    this.wasCorrect,
    this.localCount = 0,
    this.unlocked = const [],
    this.saveFailed = false,
  });

  final TriviaPhase phase;
  final TriviaQuestion? question;

  /// Número de la pregunta actual, empezando en 1.
  final int questionNumber;
  final int totalQuestions;
  final int score;
  final int correctAnswers;
  final int secondsLeft;

  /// Opción que eligió el jugador. `null` si se acabó el tiempo.
  final Pokemon? selected;

  /// `null` mientras la pregunta no está respondida.
  final bool? wasCorrect;

  /// Pokémon guardados, para el mensaje de mínimo (RF-TRV-05).
  final int localCount;
  final List<AchievementKind> unlocked;
  final bool saveFailed;

  bool get isAnswered => wasCorrect != null;

  TriviaState copyWith({
    TriviaPhase? phase,
    TriviaQuestion? question,
    int? questionNumber,
    int? totalQuestions,
    int? score,
    int? correctAnswers,
    int? secondsLeft,
    Pokemon? selected,
    bool? wasCorrect,
    bool clearAnswer = false,
    int? localCount,
    List<AchievementKind>? unlocked,
    bool? saveFailed,
  }) {
    return TriviaState(
      phase: phase ?? this.phase,
      question: question ?? this.question,
      questionNumber: questionNumber ?? this.questionNumber,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      score: score ?? this.score,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      selected: clearAnswer ? null : (selected ?? this.selected),
      wasCorrect: clearAnswer ? null : (wasCorrect ?? this.wasCorrect),
      localCount: localCount ?? this.localCount,
      unlocked: unlocked ?? this.unlocked,
      saveFailed: saveFailed ?? this.saveFailed,
    );
  }
}

/// Controla una partida: preguntas, temporizador y guardado al terminar.
///
/// `TriviaGame` tiene las reglas (puntos, aciertos, racha). Este notifier solo
/// coordina el tiempo y el estado que ve la pantalla.
class TriviaNotifier extends Notifier<TriviaState> {
  TriviaGame? _game;
  Timer? _ticker;
  Timer? _next;
  final Stopwatch _clock = Stopwatch();

  @override
  TriviaState build() {
    ref.onDispose(_cancelTimers);
    return const TriviaState();
  }

  /// Cambia la cantidad de preguntas (5 o 10) antes de iniciar una partida.
  void setQuestionCount(int count) {
    if (!triviaQuestionOptions.contains(count)) return;
    state = state.copyWith(totalQuestions: count);
  }

  /// Empieza una partida nueva con los Pokémon guardados.
  Future<void> start({int? questionCount}) async {
    _cancelTimers();
    final targetCount = questionCount ?? state.totalQuestions;
    final pokemon = await ref
        .read(pokemonRepositoryProvider)
        .watchPokemon(const PokemonFilter())
        .first;

    final pool = await _selectPlayablePool(pokemon);

    final game = TriviaGame.start(
      pokemon: pool,
      questionCount: targetCount,
      random: ref.read(triviaRandomProvider),
    );

    if (game == null) {
      state = TriviaState(
        phase: TriviaPhase.insufficient,
        totalQuestions: targetCount,
        localCount: pokemon.length,
      );
      return;
    }

    _game = game;
    state = state.copyWith(totalQuestions: targetCount);
    _showQuestion();
  }

  /// El jugador elige una opción. Se ignora si ya hay respuesta o se acabó el
  /// tiempo.
  void answer(Pokemon choice) {
    final game = _game;
    if (game == null ||
        state.phase != TriviaPhase.playing ||
        state.isAnswered) {
      return;
    }

    _ticker?.cancel();
    _clock.stop();

    final correct = choice.id == game.current.answer.id;
    game.answer(choice: choice, elapsed: _clock.elapsed);

    state = state.copyWith(
      selected: choice,
      wasCorrect: correct,
      score: game.score,
      correctAnswers: game.correctAnswers,
    );
    _scheduleNext();
  }

  void _showQuestion() {
    final game = _game!;
    _ticker?.cancel();
    _clock
      ..reset()
      ..start();

    state = state.copyWith(
      phase: TriviaPhase.playing,
      question: game.current,
      questionNumber: game.index + 1,
      score: game.score,
      correctAnswers: game.correctAnswers,
      secondsLeft: TriviaScoring.timePerQuestion.inSeconds,
      clearAnswer: true,
    );

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (state.isAnswered) return;
    final left = state.secondsLeft - 1;
    if (left <= 0) {
      _onTimeout();
    } else {
      state = state.copyWith(secondsLeft: left);
    }
  }

  void _onTimeout() {
    _ticker?.cancel();
    _clock.stop();
    _game!.timeout();
    state = state.copyWith(wasCorrect: false, secondsLeft: 0);
    _scheduleNext();
  }

  void _scheduleNext() {
    _next?.cancel();
    _next = Timer(triviaFeedbackDelay, () {
      if (_game!.isFinished) {
        unawaited(_finish());
      } else {
        _showQuestion();
      }
    });
  }

  Future<void> _finish() async {
    final game = _game!;
    _cancelTimers();

    // Se muestra el resultado de inmediato; el guardado va aparte.
    state = state.copyWith(phase: TriviaPhase.finished);

    var saveFailed = false;
    var unlocked = <AchievementKind>[];

    try {
      final repository = ref.read(triviaRepositoryProvider);

      // Sin un contador directo de partidas, se cuenta el historial completo.
      final previous = await repository.watchRanking(limit: 1 << 30).first;
      final alreadyUnlocked = (await repository.watchAchievements().first)
          .map((achievement) => achievement.kind)
          .toSet();

      final kinds = TriviaScoring.achievementsFor(
        correctAnswers: game.correctAnswers,
        totalQuestions: game.totalQuestions,
        longestStreak: game.longestStreak,
        gamesPlayed: previous.length + 1,
      ).where((kind) => !alreadyUnlocked.contains(kind)).toList();

      await repository.saveResult(
        TriviaResult(
          score: game.score,
          correctAnswers: game.correctAnswers,
          totalQuestions: game.totalQuestions,
          playedAt: DateTime.now(),
        ),
      );
      for (final kind in kinds) {
        await repository.unlock(kind);
      }
      unlocked = kinds;
    } catch (_) {
      saveFailed = true;
    }

    state = state.copyWith(unlocked: unlocked, saveFailed: saveFailed);
  }

  /// Sin conexión, prioriza los Pokémon cuya imagen ya está en caché de disco
  /// para que las siluetas se vean reales en PA-11; si hay menos del mínimo,
  /// usa el catálogo completo.
  ///
  /// Comprueba en lotes concurrentes sobre una copia barajada y se detiene al
  /// reunir un pool suficiente (`_cachedPoolTarget`) para no recorrer los
  /// ~1,025 registros uno a uno.
  static const int _cachedPoolTarget = 60;
  static const int _cacheCheckBatchSize = 16;

  Future<List<Pokemon>> _selectPlayablePool(List<Pokemon> pokemon) async {
    if (pokemon.length < TriviaGame.minimumPokemon) return pokemon;
    try {
      if (ref.read(serviceStatusProvider) == ServiceStatus.online) {
        return pokemon;
      }
      final cache = ref.read(imageCacheServiceProvider);
      final candidates = List<Pokemon>.of(pokemon)
        ..shuffle(ref.read(triviaRandomProvider));
      final cached = <Pokemon>[];

      for (var i = 0; i < candidates.length; i += _cacheCheckBatchSize) {
        final end = (i + _cacheCheckBatchSize).clamp(0, candidates.length);
        final batch = candidates.sublist(i, end);
        final hits = await Future.wait([
          for (final item in batch)
            (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                ? cache.isCached(item.imageUrl!)
                : Future.value(false),
        ]);
        for (var j = 0; j < batch.length; j++) {
          if (hits[j]) cached.add(batch[j]);
        }
        if (cached.length >= _cachedPoolTarget) break;
      }
      return cached.length >= TriviaGame.minimumPokemon ? cached : pokemon;
    } catch (_) {
      return pokemon;
    }
  }

  void _cancelTimers() {
    _ticker?.cancel();
    _next?.cancel();
    _clock.stop();
  }
}

final triviaProvider = NotifierProvider<TriviaNotifier, TriviaState>(
  TriviaNotifier.new,
);

/// Historial de partidas, del más reciente al más antiguo.
final triviaRankingProvider = StreamProvider<List<TriviaResult>>((ref) {
  return ref.watch(triviaRepositoryProvider).watchRanking();
});

/// Logros desbloqueados persistidos en la base local (RF-TRV-04, PA-11).
final triviaAchievementsProvider = StreamProvider<List<Achievement>>((ref) {
  return ref.watch(triviaRepositoryProvider).watchAchievements();
});

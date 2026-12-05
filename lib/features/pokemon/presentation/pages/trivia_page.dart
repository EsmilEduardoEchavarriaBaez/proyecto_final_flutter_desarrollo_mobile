import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/trivia.dart';
import '../../domain/trivia/trivia_game.dart';
import '../../domain/trivia/trivia_scoring.dart';
import '../providers/trivia_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/pokemon_image.dart';

/// Pestaña de trivia: «¿Quién es este Pokémon?» (RF-TRV-01).
class TriviaPage extends ConsumerWidget {
  const TriviaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trivia = ref.watch(triviaProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Trivia')),
      body: switch (trivia.phase) {
        TriviaPhase.setup => _Setup(trivia: trivia),
        TriviaPhase.notEnough => CatalogMessage(
          icon: Icons.lock_outline,
          title: 'Necesitas al menos ${TriviaGame.minimumPokemon} Pokémon',
          message:
          'Ahora tienes ${trivia.available} guardados. '
              'Descarga el catálogo para poder jugar.',
        ),
        TriviaPhase.playing => _Playing(trivia: trivia),
        TriviaPhase.finished => _Result(trivia: trivia),
      },
    );
  }
}

/// Elegir 5 o 10 preguntas y empezar.
class _Setup extends ConsumerWidget {
  const _Setup({required this.trivia});

  final TriviaState trivia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(triviaProvider.notifier);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.quiz, size: 64),
            const SizedBox(height: 16),
            Text(
              '¿Quién es este Pokémon?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text('Verás una silueta y tendrás 15 s para adivinarlo.'),
            const SizedBox(height: 24),
            Text(
              'Número de preguntas',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 5, label: Text('5')),
                ButtonSegment(value: 10, label: Text('10')),
              ],
              selected: {trivia.questionCount},
              onSelectionChanged: (s) => notifier.setQuestionCount(s.first),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => notifier.start(),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Empezar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pregunta en curso: silueta, temporizador y cuatro opciones.
class _Playing extends ConsumerWidget {
  const _Playing({required this.trivia});

  final TriviaState trivia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final question = trivia.question;
    if (question == null) return const SizedBox.shrink();

    final notifier = ref.read(triviaProvider.notifier);
    final total = trivia.game?.totalQuestions ?? 0;
    final correct = question.answer;
    final timeLimit = TriviaScoring.timePerQuestion.inSeconds;

    final image = PokemonImage(imageUrl: correct.imageUrl, size: 200);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          LinearProgressIndicator(value: trivia.secondsLeft / timeLimit),
          const SizedBox(height: 8),
          Text(
            'Pregunta ${trivia.questionNumber} de $total · '
                '${trivia.secondsLeft} s',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Expanded(
            child: Center(
              // Silueta: negro sobre la imagen hasta que se responde.
              child: trivia.revealed
                  ? image
                  : ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.black,
                  BlendMode.srcIn,
                ),
                child: image,
              ),
            ),
          ),
          if (trivia.revealed)
            Text(
              'Era ${_capitalize(correct.name)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          const SizedBox(height: 12),
          for (final option in question.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _OptionButton(
                label: _capitalize(option.name),
                color: _colorFor(option, trivia),
                onPressed: trivia.revealed
                    ? null
                    : () => notifier.answer(option),
              ),
            ),
        ],
      ),
    );
  }

  /// Verde para la correcta, rojo si la elegida es incorrecta.
  Color? _colorFor(dynamic option, TriviaState trivia) {
    if (!trivia.revealed) return null;
    final answer = trivia.question!.answer;
    if (option.id == answer.id) return Colors.green.shade700;
    if (option.id == trivia.selected?.id) return Colors.red.shade700;
    return null;
  }
}

/// Botón de opción con altura mínima de 48 dp (RNF-ACC-03).
class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: color,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// Resultado final: puntos, aciertos, racha y logros desbloqueados.
class _Result extends ConsumerWidget {
  const _Result({required this.trivia});

  final TriviaState trivia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = trivia.game;
    if (game == null) return const SizedBox.shrink();

    // gamesPlayed = 1 hasta conectar el historial de la capa data.
    final achievements = TriviaScoring.achievementsFor(
      correctAnswers: game.correctAnswers,
      totalQuestions: game.totalQuestions,
      longestStreak: game.longestStreak,
      gamesPlayed: 1,
    );
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Partida terminada', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('${game.score} puntos', style: theme.textTheme.displaySmall),
            const SizedBox(height: 8),
            Text(
              'Aciertos: ${game.correctAnswers} de ${game.totalQuestions}',
            ),
            Text('Mejor racha: ${game.longestStreak}'),
            const SizedBox(height: 16),
            if (achievements.isNotEmpty) ...[
              Text('Logros', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in achievements)
                    Chip(
                      avatar: const Icon(Icons.emoji_events, size: 18),
                      label: Text(_achievementLabel(kind)),
                    ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => ref.read(triviaProvider.notifier).reset(),
              icon: const Icon(Icons.replay),
              label: const Text('Jugar de nuevo'),
            ),
          ],
        ),
      ),
    );
  }
}

String _achievementLabel(AchievementKind kind) {
  return switch (kind) {
    AchievementKind.firstGame => 'Primera partida',
    AchievementKind.fiveInARow => 'Racha de 5',
    AchievementKind.perfectGame => 'Partida perfecta',
    AchievementKind.tenGames => 'Diez partidas',
  };
}

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
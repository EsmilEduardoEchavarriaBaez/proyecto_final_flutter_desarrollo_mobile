import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon.dart';
import '../../domain/entities/trivia.dart';
import '../../domain/trivia/trivia_game.dart';
import '../../domain/trivia/trivia_scoring.dart';
import '../providers/trivia_provider.dart';
import '../widgets/pokemon_silhouette.dart';
import 'ranking_page.dart';

class TriviaPage extends ConsumerWidget {
  const TriviaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(triviaProvider);
    final notifier = ref.read(triviaProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Trivia')),
      body: switch (state.phase) {
        TriviaPhase.idle => _Intro(
          onStart: notifier.start,
          onRanking: () => _openRanking(context),
        ),
        TriviaPhase.insufficient => _Insufficient(count: state.localCount),
        TriviaPhase.playing => _Question(
          state: state,
          onAnswer: notifier.answer,
        ),
        TriviaPhase.finished => _Result(
          state: state,
          onRestart: notifier.start,
        ),
      },
    );
  }
}

void _openRanking(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RankingPage()),
  );
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onStart, required this.onRanking});

  final Future<void> Function() onStart;
  final VoidCallback onRanking;

  @override
  Widget build(BuildContext context) {
    return _Centered(
      icon: Icons.quiz,
      title: '¿Quién es ese Pokémon?',
      message:
      'Adivina el Pokémon a partir de su silueta. '
          '$triviaQuestionCount preguntas, '
          '${TriviaScoring.timePerQuestion.inSeconds} segundos por pregunta.',
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(onPressed: onStart, child: const Text('Empezar')),
          const SizedBox(height: 8),
          TextButton(onPressed: onRanking, child: const Text('Ver ranking')),
        ],
      ),
    );
  }
}

class _Insufficient extends StatelessWidget {
  const _Insufficient({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return _Centered(
      icon: Icons.cloud_download,
      title: 'Aún no hay suficientes Pokémon',
      message:
      'Tienes $count de ${TriviaGame.minimumPokemon} necesarios. '
          'Espera a que termine la descarga del catálogo.',
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.state, required this.onAnswer});

  final TriviaState state;
  final void Function(Pokemon choice) onAnswer;

  @override
  Widget build(BuildContext context) {
    final question = state.question;
    if (question == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final answer = question.answer;
    final answered = state.isAnswered;
    final total = TriviaScoring.timePerQuestion.inSeconds;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pregunta ${state.questionNumber} de ${state.totalQuestions} · '
                'Puntaje ${state.score}',
            style: theme.textTheme.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: state.secondsLeft / total),
          const SizedBox(height: 4),
          Text(
            '${state.secondsLeft} s restantes',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Center(
            child: PokemonSilhouette(
              imageUrl: answer.imageUrl,
              revealed: answered,
            ),
          ),
          const SizedBox(height: 8),
          // El texto dice el resultado; el color no es el único indicador.
          Text(
            _feedback(state),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          for (final option in question.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: answered ? null : () => onAnswer(option),
                  icon: Icon(_optionIcon(question, option, state)),
                  label: Text(_capitalize(option.name)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.state, required this.onRestart});

  final TriviaState state;
  final Future<void> Function() onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _Centered(
      icon: Icons.emoji_events,
      title: 'Partida terminada',
      message:
      'Puntaje: ${state.score}\n'
          'Aciertos: ${state.correctAnswers} de ${state.totalQuestions}',
      extra: Column(
        children: [
          if (state.unlocked.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Logros desbloqueados', style: theme.textTheme.titleSmall),
            for (final kind in state.unlocked) Text(_achievementName(kind)),
          ],
          if (state.saveFailed) ...[
            const SizedBox(height: 16),
            Text(
              'No se pudo guardar el resultado.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      action: FilledButton(
        onPressed: onRestart,
        child: const Text('Jugar otra vez'),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({
    required this.icon,
    required this.title,
    required this.message,
    this.extra,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? extra;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            ?extra,
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

String _feedback(TriviaState state) {
  if (!state.isAnswered) return '';
  final name = _capitalize(state.question!.answer.name);
  if (state.wasCorrect == true) return 'Correcto: $name';
  if (state.selected == null) return 'Se acabó el tiempo. Era $name';
  return 'Incorrecto. Era $name';
}

IconData _optionIcon(
    TriviaQuestion question,
    Pokemon option,
    TriviaState state,
    ) {
  if (!state.isAnswered) return Icons.catching_pokemon_outlined;
  if (option.id == question.answer.id) return Icons.check_circle;
  if (option.id == state.selected?.id) return Icons.cancel;
  return Icons.catching_pokemon_outlined;
}

String _achievementName(AchievementKind kind) => switch (kind) {
  AchievementKind.firstGame => 'Primera partida',
  AchievementKind.fiveInARow => 'Cinco seguidas',
  AchievementKind.perfectGame => 'Partida perfecta',
  AchievementKind.tenGames => 'Diez partidas',
};

/// `bulbasaur` → `Bulbasaur`
String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
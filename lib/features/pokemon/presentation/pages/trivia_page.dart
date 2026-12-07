import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../../connectivity/presentation/widgets/connectivity_indicator.dart';
import '../../../settings/presentation/widgets/settings_action_button.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/trivia/trivia_game.dart';
import '../../domain/trivia/trivia_scoring.dart';
import '../providers/pokemon_catalog_providers.dart';
import '../providers/trivia_provider.dart';
import '../widgets/pokemon_formatters.dart';
import '../widgets/pokemon_silhouette.dart';
import 'ranking_page.dart';

class TriviaPage extends ConsumerWidget {
  const TriviaPage({super.key, this.onGoToCatalog});

  /// Lleva a la pestaña del catálogo desde el estado vacío (PA-15).
  final VoidCallback? onGoToCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(triviaProvider);
    final notifier = ref.read(triviaProvider.notifier);
    final localCount = ref.watch(localPokemonCountProvider).value;

    final effectivePhase =
        (state.phase == TriviaPhase.idle ||
                state.phase == TriviaPhase.insufficient) &&
            localCount != null
        ? (localCount < TriviaGame.minimumPokemon
              ? TriviaPhase.insufficient
              : TriviaPhase.idle)
        : state.phase;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.triviaTitle),
        actions: const [ConnectivityIndicator(), SettingsActionButton()],
      ),
      body: Column(
        children: [
          const LocalDataStatusBanner(),
          Expanded(
            child: switch (effectivePhase) {
              TriviaPhase.idle => _Intro(
                questionCount: state.totalQuestions,
                onQuestionCountChanged: notifier.setQuestionCount,
                onStart: notifier.start,
                onRanking: () => _openRanking(context),
              ),
              TriviaPhase.insufficient => _Insufficient(
                count: localCount ?? state.localCount,
                onGoToCatalog: onGoToCatalog,
              ),
              TriviaPhase.playing => _Question(
                state: state,
                onAnswer: notifier.answer,
              ),
              TriviaPhase.finished => _Result(
                state: state,
                onRestart: (count) => notifier.start(questionCount: count),
                onRanking: () => _openRanking(context),
              ),
            },
          ),
        ],
      ),
    );
  }
}

void _openRanking(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RankingPage()));
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.questionCount,
    required this.onQuestionCountChanged,
    required this.onStart,
    required this.onRanking,
  });

  final int questionCount;
  final ValueChanged<int> onQuestionCountChanged;
  final Future<void> Function() onStart;
  final VoidCallback onRanking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Centered(
      icon: Icons.quiz,
      title: l10n.triviaIntroTitle,
      message: l10n.triviaIntroMessage(
        questionCount,
        TriviaScoring.timePerQuestion.inSeconds,
      ),
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<int>(
            segments: [
              for (final count in triviaQuestionOptions)
                ButtonSegment(value: count, label: Text('$count')),
            ],
            selected: {questionCount},
            onSelectionChanged: (selection) =>
                onQuestionCountChanged(selection.first),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onStart, child: Text(l10n.triviaStart)),
          const SizedBox(height: 8),
          TextButton(onPressed: onRanking, child: Text(l10n.triviaViewRanking)),
        ],
      ),
    );
  }
}

class _Insufficient extends StatelessWidget {
  const _Insufficient({required this.count, this.onGoToCatalog});

  final int count;
  final VoidCallback? onGoToCatalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Centered(
      icon: Icons.cloud_download,
      title: l10n.triviaInsufficientTitle,
      message: l10n.triviaInsufficientMessage(count, TriviaGame.minimumPokemon),
      action: onGoToCatalog == null
          ? null
          : FilledButton.icon(
              onPressed: onGoToCatalog,
              icon: const Icon(Icons.catching_pokemon),
              label: Text(l10n.navCatalog),
            ),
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

    final l10n = context.l10n;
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
            l10n.triviaQuestionProgress(
              state.questionNumber,
              state.totalQuestions,
              state.score,
            ),
            style: theme.textTheme.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: state.secondsLeft / total),
          const SizedBox(height: 4),
          Text(
            l10n.triviaSecondsLeft(state.secondsLeft),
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
            _feedback(l10n, state),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          for (final option in question.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  onPressed: answered ? null : () => onAnswer(option),
                  icon: Icon(_optionIcon(question, option, state)),
                  label: Text(formatPokemonSlug(option.name)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Result extends StatefulWidget {
  const _Result({
    required this.state,
    required this.onRestart,
    required this.onRanking,
  });

  final TriviaState state;
  final Future<void> Function(int questionCount) onRestart;
  final VoidCallback onRanking;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> {
  late int _nextQuestionCount;

  @override
  void initState() {
    super.initState();
    _nextQuestionCount = widget.state.totalQuestions;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = widget.state;

    return _Centered(
      icon: Icons.emoji_events,
      title: l10n.triviaFinishedTitle,
      message: l10n.triviaFinishedSummary(
        state.score,
        state.correctAnswers,
        state.totalQuestions,
      ),
      extra: Column(
        children: [
          if (state.unlocked.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.triviaUnlockedAchievements,
              style: theme.textTheme.titleSmall,
            ),
            for (final kind in state.unlocked)
              Text(formatAchievementLabel(l10n, kind)),
          ],
          if (state.saveFailed) ...[
            const SizedBox(height: 16),
            Text(
              l10n.triviaSaveFailed,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<int>(
            segments: [
              for (final count in triviaQuestionOptions)
                ButtonSegment(value: count, label: Text('$count')),
            ],
            selected: {_nextQuestionCount},
            onSelectionChanged: (selection) =>
                setState(() => _nextQuestionCount = selection.first),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => widget.onRestart(_nextQuestionCount),
            child: Text(l10n.triviaPlayAgain),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: widget.onRanking,
            child: Text(l10n.triviaViewRanking),
          ),
        ],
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
      child: SingleChildScrollView(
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
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

String _feedback(AppLocalizations l10n, TriviaState state) {
  if (!state.isAnswered) return '';
  final name = formatPokemonSlug(state.question!.answer.name);
  if (state.wasCorrect == true) return l10n.triviaCorrectFeedback(name);
  if (state.selected == null) return l10n.triviaTimeoutFeedback(name);
  return l10n.triviaWrongFeedback(name);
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

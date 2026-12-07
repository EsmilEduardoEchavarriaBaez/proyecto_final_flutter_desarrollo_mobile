import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../domain/entities/trivia.dart';
import '../providers/trivia_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/pokemon_formatters.dart';

/// Historial de partidas de trivia (RF-TRV-03).
class RankingPage extends ConsumerWidget {
  const RankingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ranking = ref.watch(triviaRankingProvider);
    final achievements =
        ref.watch(triviaAchievementsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rankingTitle)),
      body: ranking.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => CatalogMessage(
          icon: Icons.error_outline,
          title: l10n.rankingErrorTitle,
          message: l10n.rankingErrorMessage,
        ),
        data: (results) {
          if (results.isEmpty && achievements.isEmpty) {
            return CatalogMessage(
              icon: Icons.emoji_events_outlined,
              title: l10n.rankingEmptyTitle,
              message: l10n.rankingEmptyMessage,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _AchievementsSection(unlocked: achievements),
              const SizedBox(height: 16),
              if (results.isEmpty)
                CatalogMessage(
                  icon: Icons.emoji_events_outlined,
                  title: l10n.rankingEmptyTitle,
                  message: l10n.rankingEmptyMessage,
                )
              else
                for (var i = 0; i < results.length; i++) ...[
                  if (i > 0) const Divider(),
                  _RankingTile(position: i + 1, result: results[i]),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _AchievementsSection extends StatelessWidget {
  const _AchievementsSection({required this.unlocked});

  final List<Achievement> unlocked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final unlockedKinds = {for (final a in unlocked) a.kind};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.triviaUnlockedAchievements,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final kind in AchievementKind.values)
              Chip(
                avatar: Icon(
                  unlockedKinds.contains(kind)
                      ? Icons.emoji_events
                      : Icons.lock_outline,
                  size: 18,
                  color: unlockedKinds.contains(kind)
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
                label: Text(formatAchievementLabel(l10n, kind)),
              ),
          ],
        ),
      ],
    );
  }
}

class _RankingTile extends StatelessWidget {
  const _RankingTile({required this.position, required this.result});

  final int position;
  final TriviaResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Text('$position')),
      title: Text(l10n.rankingPoints(result.score)),
      subtitle: Text(
        l10n.rankingTileSubtitle(
          result.correctAnswers,
          result.totalQuestions,
          _formatDate(result.playedAt),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

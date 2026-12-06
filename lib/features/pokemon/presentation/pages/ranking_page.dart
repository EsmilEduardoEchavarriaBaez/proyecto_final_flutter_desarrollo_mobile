import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n.dart';
import '../../domain/entities/trivia.dart';
import '../providers/trivia_provider.dart';
import '../widgets/catalog_message.dart';

/// Historial de partidas de trivia (RF-TRV-03).
class RankingPage extends ConsumerWidget {
  const RankingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ranking = ref.watch(triviaRankingProvider);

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
          if (results.isEmpty) {
            return CatalogMessage(
              icon: Icons.emoji_events_outlined,
              title: l10n.rankingEmptyTitle,
              message: l10n.rankingEmptyMessage,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) =>
                _RankingTile(position: index + 1, result: results[index]),
          );
        },
      ),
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

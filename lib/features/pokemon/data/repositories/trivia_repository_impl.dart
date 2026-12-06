import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/trivia.dart';
import '../../domain/repositories/trivia_repository.dart';

/// Persistencia local de resultados y logros de la trivia en Drift
/// (`RF-TRV-03`, `RF-TRV-04`, `PS-11`).
///
/// Estas tablas son exclusivas del usuario: la sincronización y la restauración
/// remoto → local nunca las modifican (`OF-21`).
class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<TriviaResult>> watchRanking({int limit = 10}) {
    final table = _db.triviaResultTable;
    final query = _db.select(table)
      ..orderBy([
        (row) => OrderingTerm.desc(row.score),
        (row) => OrderingTerm.desc(row.playedAt),
      ])
      ..limit(limit);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          TriviaResult(
            id: row.id,
            score: row.score,
            correctAnswers: row.correctAnswers,
            totalQuestions: row.totalQuestions,
            playedAt: row.playedAt,
          ),
      ],
    );
  }

  @override
  Stream<List<Achievement>> watchAchievements() {
    final table = _db.achievementTable;
    final query = _db.select(table)
      ..orderBy([(row) => OrderingTerm.asc(row.unlockedAt)]);

    return query.watch().map((rows) {
      final result = <Achievement>[];
      for (final row in rows) {
        final kind = _parseKind(row.kind);
        if (kind != null) {
          result.add(Achievement(kind: kind, unlockedAt: row.unlockedAt));
        }
      }
      return result;
    });
  }

  @override
  Future<void> saveResult(TriviaResult result) async {
    await _db
        .into(_db.triviaResultTable)
        .insert(
          TriviaResultTableCompanion.insert(
            score: result.score,
            correctAnswers: result.correctAnswers,
            totalQuestions: result.totalQuestions,
            playedAt: Value(result.playedAt),
          ),
        );
  }

  @override
  Future<void> unlock(AchievementKind kind) async {
    await _db
        .into(_db.achievementTable)
        .insert(
          AchievementTableCompanion.insert(
            kind: kind.name,
            unlockedAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  AchievementKind? _parseKind(String raw) {
    for (final kind in AchievementKind.values) {
      if (kind.name == raw) return kind;
    }
    return null;
  }
}

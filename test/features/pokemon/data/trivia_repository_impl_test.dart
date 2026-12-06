import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/trivia_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/trivia.dart';

void main() {
  late AppDatabase db;
  late TriviaRepositoryImpl repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = TriviaRepositoryImpl(db);
  });

  tearDown(() => db.close());

  test(
    'watchRanking ordena por puntuación descendente y respeta el límite',
    () async {
      await repository.saveResult(
        TriviaResult(
          score: 300,
          correctAnswers: 3,
          totalQuestions: 5,
          playedAt: DateTime(2026, 12, 1, 10, 0),
        ),
      );
      await repository.saveResult(
        TriviaResult(
          score: 700,
          correctAnswers: 5,
          totalQuestions: 5,
          playedAt: DateTime(2026, 12, 1, 11, 0),
        ),
      );
      await repository.saveResult(
        TriviaResult(
          score: 500,
          correctAnswers: 4,
          totalQuestions: 5,
          playedAt: DateTime(2026, 12, 1, 12, 0),
        ),
      );

      final top2 = await repository.watchRanking(limit: 2).first;
      expect(top2.map((r) => r.score), [700, 500]);
      expect(top2.first.id, isNotNull);
    },
  );

  test(
    'unlock guarda el logro y no sobreescribe la fecha si se repite',
    () async {
      await repository.unlock(AchievementKind.firstGame);
      final firstRead = await repository.watchAchievements().first;
      expect(firstRead.length, 1);
      expect(firstRead.first.kind, AchievementKind.firstGame);

      final originalDate = firstRead.first.unlockedAt;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repository.unlock(AchievementKind.firstGame);
      await repository.unlock(AchievementKind.perfectGame);

      final secondRead = await repository.watchAchievements().first;
      expect(secondRead.map((a) => a.kind), [
        AchievementKind.firstGame,
        AchievementKind.perfectGame,
      ]);
      expect(secondRead.first.unlockedAt, originalDate);
    },
  );
}

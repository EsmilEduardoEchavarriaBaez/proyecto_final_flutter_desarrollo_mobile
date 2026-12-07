import '../entities/trivia.dart';

/// Reglas de puntuación y logros de la trivia (RF-TRV-02, RF-TRV-04).
///
/// Es Dart puro: no importa Flutter ni la base de datos.
class TriviaScoring {
  const TriviaScoring._();

  static const int basePoints = 100;
  static const int maxBonusPoints = 50;
  static const Duration timePerQuestion = Duration(seconds: 15);

  /// Puntos por una respuesta: 0 si es incorrecta; si es correcta, base más
  /// un bono que disminuye con el tiempo usado.
  static int pointsFor({required bool correct, required Duration elapsed}) {
    if (!correct) return 0;
    final remaining = timePerQuestion - elapsed;
    if (remaining <= Duration.zero) return basePoints;
    final ratio = remaining.inMilliseconds / timePerQuestion.inMilliseconds;
    return basePoints + (maxBonusPoints * ratio).round();
  }

  /// Logros que se desbloquean con un resultado.
  static Set<AchievementKind> achievementsFor({
    required int correctAnswers,
    required int totalQuestions,
    required int longestStreak,
    required int gamesPlayed,
  }) {
    return {
      if (gamesPlayed >= 1) AchievementKind.firstGame,
      if (longestStreak >= 5) AchievementKind.fiveInARow,
      if (totalQuestions > 0 && correctAnswers == totalQuestions)
        AchievementKind.perfectGame,
      if (gamesPlayed >= 10) AchievementKind.tenGames,
    };
  }
}

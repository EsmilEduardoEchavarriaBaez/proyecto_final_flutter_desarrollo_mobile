// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get navCatalog => 'Catálogo';

  @override
  String get navFavorites => 'Favoritos';

  @override
  String get navTrivia => 'Trivia';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaIntroTitle => '¿Quién es ese Pokémon?';

  @override
  String triviaIntroMessage(int questions, int seconds) {
    return 'Adivina el Pokémon a partir de su silueta. $questions preguntas, $seconds segundos por pregunta.';
  }

  @override
  String get triviaStart => 'Empezar';

  @override
  String get triviaViewRanking => 'Ver ranking';

  @override
  String get triviaInsufficientTitle => 'Aún no hay suficientes Pokémon';

  @override
  String triviaInsufficientMessage(int count, int minimum) {
    return 'Tienes $count de $minimum necesarios. Espera a que termine la descarga del catálogo.';
  }

  @override
  String triviaQuestionProgress(int current, int total, int score) {
    return 'Pregunta $current de $total · Puntaje $score';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    return '$seconds s restantes';
  }

  @override
  String triviaCorrectFeedback(String name) {
    return 'Correcto: $name';
  }

  @override
  String triviaTimeoutFeedback(String name) {
    return 'Se acabó el tiempo. Era $name';
  }

  @override
  String triviaWrongFeedback(String name) {
    return 'Incorrecto. Era $name';
  }

  @override
  String get triviaFinishedTitle => 'Partida terminada';

  @override
  String triviaFinishedSummary(int score, int correct, int total) {
    return 'Puntaje: $score\nAciertos: $correct de $total';
  }

  @override
  String get triviaUnlockedAchievements => 'Logros desbloqueados';

  @override
  String get triviaSaveFailed => 'No se pudo guardar el resultado.';

  @override
  String get triviaPlayAgain => 'Jugar otra vez';

  @override
  String get achievementFirstGame => 'Primera partida';

  @override
  String get achievementFiveInARow => 'Cinco seguidas';

  @override
  String get achievementPerfectGame => 'Partida perfecta';

  @override
  String get achievementTenGames => 'Diez partidas';

  @override
  String get silhouetteRevealed => 'Pokémon revelado';

  @override
  String get silhouetteHidden => 'Silueta oculta';

  @override
  String get rankingTitle => 'Ranking';

  @override
  String get rankingErrorTitle => 'Ranking no disponible';

  @override
  String get rankingErrorMessage => 'No se pudo leer el historial de partidas.';

  @override
  String get rankingEmptyTitle => 'Aún no hay partidas';

  @override
  String get rankingEmptyMessage =>
      'Juega una partida de trivia para aparecer aquí.';

  @override
  String rankingPoints(int score) {
    return '$score puntos';
  }

  @override
  String rankingTileSubtitle(int correct, int total, String date) {
    return 'Aciertos $correct de $total · $date';
  }

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsAppearanceSection => 'Apariencia';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsLanguageSection => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Sistema';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsStorageSection => 'Almacenamiento';

  @override
  String get settingsClearImageCache => 'Limpiar caché de imágenes';

  @override
  String get settingsClearImageCacheSubtitle =>
      'Libera las imágenes guardadas en disco (máx. 300 imágenes, 30 días)';

  @override
  String get settingsImageCacheCleared => 'Caché de imágenes limpiada.';

  @override
  String get settingsDebugSection => 'Depuración';
}

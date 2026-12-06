// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get navCatalog => 'Catalog';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navTrivia => 'Trivia';

  @override
  String get navSettings => 'Settings';

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaIntroTitle => 'Who\'s that Pokémon?';

  @override
  String triviaIntroMessage(int questions, int seconds) {
    return 'Guess the Pokémon from its silhouette. $questions questions, $seconds seconds per question.';
  }

  @override
  String get triviaStart => 'Start';

  @override
  String get triviaViewRanking => 'View ranking';

  @override
  String get triviaInsufficientTitle => 'Not enough Pokémon yet';

  @override
  String triviaInsufficientMessage(int count, int minimum) {
    return 'You have $count of $minimum required. Wait for the catalog download to finish.';
  }

  @override
  String triviaQuestionProgress(int current, int total, int score) {
    return 'Question $current of $total · Score $score';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    return '$seconds s left';
  }

  @override
  String triviaCorrectFeedback(String name) {
    return 'Correct: $name';
  }

  @override
  String triviaTimeoutFeedback(String name) {
    return 'Time\'s up. It was $name';
  }

  @override
  String triviaWrongFeedback(String name) {
    return 'Incorrect. It was $name';
  }

  @override
  String get triviaFinishedTitle => 'Game over';

  @override
  String triviaFinishedSummary(int score, int correct, int total) {
    return 'Score: $score\nCorrect: $correct of $total';
  }

  @override
  String get triviaUnlockedAchievements => 'Unlocked achievements';

  @override
  String get triviaSaveFailed => 'Could not save the result.';

  @override
  String get triviaPlayAgain => 'Play again';

  @override
  String get achievementFirstGame => 'First game';

  @override
  String get achievementFiveInARow => 'Five in a row';

  @override
  String get achievementPerfectGame => 'Perfect game';

  @override
  String get achievementTenGames => 'Ten games';

  @override
  String get silhouetteRevealed => 'Revealed Pokémon';

  @override
  String get silhouetteHidden => 'Hidden silhouette';

  @override
  String get rankingTitle => 'Ranking';

  @override
  String get rankingErrorTitle => 'Ranking unavailable';

  @override
  String get rankingErrorMessage => 'Could not read game history.';

  @override
  String get rankingEmptyTitle => 'No games yet';

  @override
  String get rankingEmptyMessage => 'Play a trivia game to appear here.';

  @override
  String rankingPoints(int score) {
    return '$score points';
  }

  @override
  String rankingTileSubtitle(int correct, int total, String date) {
    return 'Correct $correct of $total · $date';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsStorageSection => 'Storage';

  @override
  String get settingsClearImageCache => 'Clear image cache';

  @override
  String get settingsClearImageCacheSubtitle =>
      'Frees cached images on disk (max 300 images, 30 days)';

  @override
  String get settingsImageCacheCleared => 'Image cache cleared.';

  @override
  String get settingsDebugSection => 'Debug';
}

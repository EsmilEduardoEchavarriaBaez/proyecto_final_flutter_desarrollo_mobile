import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'Pokédex'**
  String get appTitle;

  /// No description provided for @navCatalog.
  ///
  /// In es, this message translates to:
  /// **'Catálogo'**
  String get navCatalog;

  /// No description provided for @navFavorites.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get navFavorites;

  /// No description provided for @navTrivia.
  ///
  /// In es, this message translates to:
  /// **'Trivia'**
  String get navTrivia;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @triviaTitle.
  ///
  /// In es, this message translates to:
  /// **'Trivia'**
  String get triviaTitle;

  /// No description provided for @triviaIntroTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Quién es ese Pokémon?'**
  String get triviaIntroTitle;

  /// No description provided for @triviaIntroMessage.
  ///
  /// In es, this message translates to:
  /// **'Adivina el Pokémon a partir de su silueta. {questions} preguntas, {seconds} segundos por pregunta.'**
  String triviaIntroMessage(int questions, int seconds);

  /// No description provided for @triviaStart.
  ///
  /// In es, this message translates to:
  /// **'Empezar'**
  String get triviaStart;

  /// No description provided for @triviaViewRanking.
  ///
  /// In es, this message translates to:
  /// **'Ver ranking'**
  String get triviaViewRanking;

  /// No description provided for @triviaInsufficientTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay suficientes Pokémon'**
  String get triviaInsufficientTitle;

  /// No description provided for @triviaInsufficientMessage.
  ///
  /// In es, this message translates to:
  /// **'Tienes {count} de {minimum} necesarios. Espera a que termine la descarga del catálogo.'**
  String triviaInsufficientMessage(int count, int minimum);

  /// No description provided for @triviaQuestionProgress.
  ///
  /// In es, this message translates to:
  /// **'Pregunta {current} de {total} · Puntaje {score}'**
  String triviaQuestionProgress(int current, int total, int score);

  /// No description provided for @triviaSecondsLeft.
  ///
  /// In es, this message translates to:
  /// **'{seconds} s restantes'**
  String triviaSecondsLeft(int seconds);

  /// No description provided for @triviaCorrectFeedback.
  ///
  /// In es, this message translates to:
  /// **'Correcto: {name}'**
  String triviaCorrectFeedback(String name);

  /// No description provided for @triviaTimeoutFeedback.
  ///
  /// In es, this message translates to:
  /// **'Se acabó el tiempo. Era {name}'**
  String triviaTimeoutFeedback(String name);

  /// No description provided for @triviaWrongFeedback.
  ///
  /// In es, this message translates to:
  /// **'Incorrecto. Era {name}'**
  String triviaWrongFeedback(String name);

  /// No description provided for @triviaFinishedTitle.
  ///
  /// In es, this message translates to:
  /// **'Partida terminada'**
  String get triviaFinishedTitle;

  /// No description provided for @triviaFinishedSummary.
  ///
  /// In es, this message translates to:
  /// **'Puntaje: {score}\nAciertos: {correct} de {total}'**
  String triviaFinishedSummary(int score, int correct, int total);

  /// No description provided for @triviaUnlockedAchievements.
  ///
  /// In es, this message translates to:
  /// **'Logros desbloqueados'**
  String get triviaUnlockedAchievements;

  /// No description provided for @triviaSaveFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el resultado.'**
  String get triviaSaveFailed;

  /// No description provided for @triviaPlayAgain.
  ///
  /// In es, this message translates to:
  /// **'Jugar otra vez'**
  String get triviaPlayAgain;

  /// No description provided for @achievementFirstGame.
  ///
  /// In es, this message translates to:
  /// **'Primera partida'**
  String get achievementFirstGame;

  /// No description provided for @achievementFiveInARow.
  ///
  /// In es, this message translates to:
  /// **'Cinco seguidas'**
  String get achievementFiveInARow;

  /// No description provided for @achievementPerfectGame.
  ///
  /// In es, this message translates to:
  /// **'Partida perfecta'**
  String get achievementPerfectGame;

  /// No description provided for @achievementTenGames.
  ///
  /// In es, this message translates to:
  /// **'Diez partidas'**
  String get achievementTenGames;

  /// No description provided for @silhouetteRevealed.
  ///
  /// In es, this message translates to:
  /// **'Pokémon revelado'**
  String get silhouetteRevealed;

  /// No description provided for @silhouetteHidden.
  ///
  /// In es, this message translates to:
  /// **'Silueta oculta'**
  String get silhouetteHidden;

  /// No description provided for @rankingTitle.
  ///
  /// In es, this message translates to:
  /// **'Ranking'**
  String get rankingTitle;

  /// No description provided for @rankingErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'Ranking no disponible'**
  String get rankingErrorTitle;

  /// No description provided for @rankingErrorMessage.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el historial de partidas.'**
  String get rankingErrorMessage;

  /// No description provided for @rankingEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay partidas'**
  String get rankingEmptyTitle;

  /// No description provided for @rankingEmptyMessage.
  ///
  /// In es, this message translates to:
  /// **'Juega una partida de trivia para aparecer aquí.'**
  String get rankingEmptyMessage;

  /// No description provided for @rankingPoints.
  ///
  /// In es, this message translates to:
  /// **'{score} puntos'**
  String rankingPoints(int score);

  /// No description provided for @rankingTileSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Aciertos {correct} de {total} · {date}'**
  String rankingTileSubtitle(int correct, int total, String date);

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get settingsLanguageSection;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageSpanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get settingsLanguageSpanish;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsStorageSection.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento'**
  String get settingsStorageSection;

  /// No description provided for @settingsClearImageCache.
  ///
  /// In es, this message translates to:
  /// **'Limpiar caché de imágenes'**
  String get settingsClearImageCache;

  /// No description provided for @settingsClearImageCacheSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Libera las imágenes guardadas en disco (máx. 300 imágenes, 30 días)'**
  String get settingsClearImageCacheSubtitle;

  /// No description provided for @settingsImageCacheCleared.
  ///
  /// In es, this message translates to:
  /// **'Caché de imágenes limpiada.'**
  String get settingsImageCacheCleared;

  /// No description provided for @settingsDebugSection.
  ///
  /// In es, this message translates to:
  /// **'Depuración'**
  String get settingsDebugSection;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

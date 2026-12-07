import '../../../../l10n/l10n.dart';
import '../../domain/entities/trivia.dart';

/// Formatea un identificador estilo PokeAPI (`bulbasaur`, `fire-stone`,
/// `charizard-mega-x`) a texto legible (`Bulbasaur`, `Fire Stone`,
/// `Charizard Mega X`).
String formatPokemonSlug(String raw) {
  return raw
      .split('-')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

/// Formatea el número de Pokédex nacional (`25` → `#0025`).
String formatDexNumber(int number) {
  return '#${number.toString().padLeft(4, '0')}';
}

/// Nombre localizado de un logro de trivia (compartido entre Trivia y Ranking).
String formatAchievementLabel(AppLocalizations l10n, AchievementKind kind) =>
    switch (kind) {
      AchievementKind.firstGame => l10n.achievementFirstGame,
      AchievementKind.fiveInARow => l10n.achievementFiveInARow,
      AchievementKind.perfectGame => l10n.achievementPerfectGame,
      AchievementKind.tenGames => l10n.achievementTenGames,
    };

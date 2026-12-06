/// Formatea un identificador estilo PokeAPI (`fire-stone`, `charizard-mega-x`)
/// a texto legible (`Fire Stone`, `Charizard Mega X`).
String formatPokemonSlug(String raw) {
  return raw
      .split('-')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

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

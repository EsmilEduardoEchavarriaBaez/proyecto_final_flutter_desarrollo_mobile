/// Pokémon tal como llega de PokeAPI (DTO: objeto de transferencia de datos).
///
/// Solo existe en la capa de datos. Aquí se concentra el conocimiento de la
/// forma del JSON: si la API cambia, este es el único archivo que se toca.
library;

/// Tipo de un Pokémon tal como llega de PokeAPI.
class PokemonTypeDto {
  const PokemonTypeDto({required this.id, required this.name});

  final int id;
  final String name;
}

class PokemonDto {
  /// Pokémon tal como llega de PokeAPI (DTO: objeto de transferencia de datos).
  ///
  /// Solo existe en la capa de datos. Aquí se concentra el conocimiento de la
  /// forma del JSON: si la API cambia, este es el único archivo que se toca.

  const PokemonDto({
    required this.id,
    required this.dexNumber,
    required this.name,
    required this.types,
    required this.imageUrl,
  });

  final int id;
  final int dexNumber;
  final String name;
  final List<PokemonTypeDto> types;
  final String? imageUrl;

  /// Crea el DTO a partir de un elemento de la lista `pokemon` de la
  /// respuesta de `pokemonPageQuery`.
  factory PokemonDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int;
    final typeRows = json['pokemontypes'] as List<dynamic>? ?? [];
    final spriteRows = json['pokemonsprites'] as List<dynamic>? ?? [];

    return PokemonDto(
      id: id,
      // El número de la Pokédex nacional es el id de la especie.
      dexNumber: json['pokemon_species_id'] as int? ?? id,
      name: json['name'] as String,
      types: typeRows.map((row) {
        final type = row['type'] as Map<String, dynamic>;
        return PokemonTypeDto(
          id: type['id'] as int,
          name: type['name'] as String,
        );
      }).toList(),
      imageUrl: spriteRows.isEmpty
          ? null
          : _pickImageUrl(spriteRows.first['sprites']),
    );
  }

  static String? _pickImageUrl(dynamic sprites) {
    if (sprites is! Map<String, dynamic>) return null;

    final officialArtwork =
        sprites['other']?['official-artwork']?['front_default'] as String?;
    return officialArtwork ?? sprites['front_default'] as String?;
  }
}

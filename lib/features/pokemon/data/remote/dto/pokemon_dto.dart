/// Pokémon tal como llega de PokeAPI (DTO: objeto de transferencia de datos).
///
/// Solo existe en la capa de datos. Aquí se concentra el conocimiento de la
/// forma del JSON: si la API cambia, este es el único lugar que se toca.
library;

/// Tipo de un Pokémon tal como llega de PokeAPI.
class PokemonTypeDto {
  const PokemonTypeDto({required this.id, required this.name});

  final int id;
  final String name;

  /// Lee la lista `pokemontypes` (ya ordenada por `slot`).
  static List<PokemonTypeDto> listFromJson(Object? rows) {
    return [
      for (final row in rows as List<dynamic>? ?? const [])
        PokemonTypeDto(
          id: row['type']['id'] as int,
          name: row['type']['name'] as String,
        ),
    ];
  }
}

/// URLs de imagen de un Pokémon, leídas del fragmento `Sprites` de las
/// consultas (ver `pokemon_queries.dart`).
class SpritesDto {
  const SpritesDto({this.imageUrl, this.shinyImageUrl});

  /// Lee la lista `pokemonsprites`: la ilustración oficial si existe y, si
  /// no, el sprite frontal (RF-DET-01).
  factory SpritesDto.fromJson(Object? rows) {
    final list = rows as List<dynamic>? ?? const [];
    if (list.isEmpty) return const SpritesDto();
    final sprites = list.first as Map<String, dynamic>;
    return SpritesDto(
      imageUrl: _url(sprites['artwork']) ?? _url(sprites['front']),
      shinyImageUrl:
          _url(sprites['artworkShiny']) ?? _url(sprites['frontShiny']),
    );
  }

  final String? imageUrl;
  final String? shinyImageUrl;

  /// `sprites(path: ...)` devuelve `null` o un texto cuando la ruta existe.
  static String? _url(Object? value) => value is String ? value : null;
}

/// Un Pokémon del catálogo (consulta `PokemonPage`).
class PokemonDto {
  const PokemonDto({
    required this.id,
    required this.dexNumber,
    required this.name,
    required this.types,
    required this.imageUrl,
    this.heightDm = 0,
    this.weightHg = 0,
    this.baseTotal = 0,
  });

  /// Crea el DTO a partir de un elemento de la lista `pokemon` de la
  /// respuesta.
  factory PokemonDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int;
    final stats = json['pokemonstats'] as List<dynamic>? ?? const [];

    return PokemonDto(
      id: id,
      // El número de la Pokédex nacional es el id de la especie.
      dexNumber: json['pokemon_species_id'] as int? ?? id,
      name: json['name'] as String,
      types: PokemonTypeDto.listFromJson(json['pokemontypes']),
      imageUrl: SpritesDto.fromJson(json['pokemonsprites']).imageUrl,
      heightDm: json['height'] as int? ?? 0,
      weightHg: json['weight'] as int? ?? 0,
      baseTotal: stats.fold(0, (sum, row) => sum + (row['base_stat'] as int)),
    );
  }

  final int id;
  final int dexNumber;
  final String name;
  final List<PokemonTypeDto> types;
  final String? imageUrl;

  /// Altura en decímetros, como la envía PokeAPI.
  final int heightDm;

  /// Peso en hectogramos, como lo envía PokeAPI.
  final int weightHg;

  /// Suma de las estadísticas base.
  final int baseTotal;
}

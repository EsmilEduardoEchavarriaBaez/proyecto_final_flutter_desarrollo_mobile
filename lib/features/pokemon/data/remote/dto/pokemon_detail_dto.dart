import 'pokemon_dto.dart';

/// Detalle de un Pokémon tal como llega de la consulta `PokemonDetail`.
///
/// Guarda los datos casi sin transformar; las decisiones (qué efecto mostrar,
/// cuál es el disparador principal de una evolución...) las toma
/// `PokemonDetailMapper`, así se pueden probar por separado.
class PokemonDetailDto {
  const PokemonDetailDto({
    required this.pokemon,
    required this.shinyImageUrl,
    required this.stats,
    required this.abilities,
    required this.moves,
    required this.eggGroups,
    required this.evolutionChain,
    required this.varieties,
  });

  /// Lee el primer elemento de la lista `pokemon` de la respuesta.
  factory PokemonDetailDto.fromJson(Map<String, dynamic> json) {
    final species = json['pokemonspecy'] as Map<String, dynamic>?;
    final chain = species?['evolutionchain'] as Map<String, dynamic>?;

    return PokemonDetailDto(
      // Los campos del catálogo se leen igual que en `PokemonPage`.
      pokemon: PokemonDto.fromJson(json),
      shinyImageUrl: SpritesDto.fromJson(json['pokemonsprites']).shinyImageUrl,
      stats: [
        for (final row in json['pokemonstats'] as List<dynamic>)
          StatDto(
            name: row['stat']['name'] as String,
            baseValue: row['base_stat'] as int,
          ),
      ],
      abilities: [
        for (final row in json['pokemonabilities'] as List<dynamic>)
          AbilityDto.fromJson(row as Map<String, dynamic>),
      ],
      moves: MoveDto.listFromJson(json['pokemonmoves']),
      eggGroups: [
        for (final row in species?['pokemonegggroups'] as List<dynamic>? ?? [])
          (
            id: row['egggroup']['id'] as int,
            name: row['egggroup']['name'] as String,
          ),
      ],
      evolutionChain: [
        for (final row in chain?['pokemonspecies'] as List<dynamic>? ?? [])
          EvolutionSpeciesDto.fromJson(row as Map<String, dynamic>),
      ],
      varieties: [
        for (final row in species?['pokemons'] as List<dynamic>? ?? [])
          VarietyDto.fromJson(row as Map<String, dynamic>),
      ],
    );
  }

  final PokemonDto pokemon;
  final String? shinyImageUrl;
  final List<StatDto> stats;
  final List<AbilityDto> abilities;
  final List<MoveDto> moves;
  final List<({int id, String name})> eggGroups;

  /// Todas las especies de la cadena evolutiva, ordenadas por id.
  final List<EvolutionSpeciesDto> evolutionChain;

  /// Pokémon de la especie: el de por defecto y sus variantes.
  final List<VarietyDto> varieties;
}

class StatDto {
  const StatDto({required this.name, required this.baseValue});

  final String name;
  final int baseValue;
}

class AbilityDto {
  const AbilityDto({
    required this.id,
    required this.name,
    required this.slot,
    required this.isHidden,
    this.spanishText,
    this.englishShortEffect,
  });

  factory AbilityDto.fromJson(Map<String, dynamic> json) {
    final ability = json['ability'] as Map<String, dynamic>;
    final spanish = ability['abilityflavortexts'] as List<dynamic>? ?? [];
    final english = ability['abilityeffecttexts'] as List<dynamic>? ?? [];

    return AbilityDto(
      id: ability['id'] as int,
      name: ability['name'] as String,
      slot: json['slot'] as int,
      isHidden: json['is_hidden'] as bool,
      spanishText: spanish.isEmpty
          ? null
          : spanish.first['flavor_text'] as String?,
      englishShortEffect: english.isEmpty
          ? null
          : english.first['short_effect'] as String?,
    );
  }

  final int id;
  final String name;
  final int slot;
  final bool isHidden;

  /// Descripción en español de la versión más reciente que la tenga.
  final String? spanishText;

  /// Resumen del efecto en inglés; respaldo si no hay texto en español.
  final String? englishShortEffect;
}

class MoveDto {
  const MoveDto({
    required this.id,
    required this.name,
    required this.versionGroup,
    required this.learnMethod,
    required this.level,
  });

  static List<MoveDto> listFromJson(Object? rows) {
    return [
      for (final row in rows as List<dynamic>? ?? const [])
        MoveDto(
          id: row['move']['id'] as int,
          name: row['move']['name'] as String,
          versionGroup: row['versiongroup']['name'] as String,
          learnMethod: row['movelearnmethod']['name'] as String,
          level: row['level'] as int? ?? 0,
        ),
    ];
  }

  final int id;
  final String name;
  final String versionGroup;
  final String learnMethod;

  /// PokeAPI envía 0 cuando el nivel no aplica (MT, tutor, huevo) y también
  /// para los movimientos que se aprenden al evolucionar.
  final int level;
}

/// Una especie de la cadena evolutiva.
class EvolutionSpeciesDto {
  const EvolutionSpeciesDto({
    required this.id,
    required this.name,
    required this.evolvesFromId,
    required this.methods,
  });

  factory EvolutionSpeciesDto.fromJson(Map<String, dynamic> json) {
    return EvolutionSpeciesDto(
      id: json['id'] as int,
      name: json['name'] as String,
      evolvesFromId: json['evolves_from_species_id'] as int?,
      methods: [
        for (final row in json['pokemonevolutions'] as List<dynamic>? ?? [])
          EvolutionMethodDto(
            trigger: row['evolutiontrigger']?['name'] as String? ?? 'other',
            minLevel: row['min_level'] as int?,
            minHappiness: row['min_happiness'] as int?,
            timeOfDay: row['time_of_day'] as String? ?? '',
            item: row['item']?['name'] as String?,
          ),
      ],
    );
  }

  final int id;
  final String name;

  /// Especie de la que evoluciona; `null` en la primera de la cadena.
  final int? evolvesFromId;

  /// Formas de llegar a esta especie. Puede haber varias: cambian según el
  /// juego (Leafeon evoluciona por lugar en unos juegos y con piedra en otros).
  final List<EvolutionMethodDto> methods;
}

class EvolutionMethodDto {
  const EvolutionMethodDto({
    required this.trigger,
    this.minLevel,
    this.minHappiness,
    this.timeOfDay = '',
    this.item,
  });

  final String trigger;
  final int? minLevel;
  final int? minHappiness;
  final String timeOfDay;
  final String? item;
}

/// Un Pokémon de la especie (forma por defecto o variante).
class VarietyDto {
  const VarietyDto({
    required this.id,
    required this.name,
    required this.isDefault,
    required this.types,
    this.imageUrl,
    this.shinyImageUrl,
    this.moves = const [],
  });

  factory VarietyDto.fromJson(Map<String, dynamic> json) {
    final sprites = SpritesDto.fromJson(json['pokemonsprites']);
    return VarietyDto(
      id: json['id'] as int,
      name: json['name'] as String,
      isDefault: json['is_default'] as bool,
      types: PokemonTypeDto.listFromJson(json['pokemontypes']),
      imageUrl: sprites.imageUrl,
      shinyImageUrl: sprites.shinyImageUrl,
      moves: MoveDto.listFromJson(json['pokemonmoves']),
    );
  }

  final int id;
  final String name;
  final bool isDefault;
  final List<PokemonTypeDto> types;
  final String? imageUrl;
  final String? shinyImageUrl;
  final List<MoveDto> moves;
}

/// Tabla de tipos de la consulta `TypeChart` (RF-DET-06).
class TypeChartDto {
  const TypeChartDto({required this.types, required this.efficacies});

  factory TypeChartDto.fromJson(Map<String, dynamic> json) {
    return TypeChartDto(
      types: [
        for (final row in json['type'] as List<dynamic>)
          (id: row['id'] as int, name: row['name'] as String),
      ],
      efficacies: [
        for (final row in json['typeefficacy'] as List<dynamic>)
          (
            attackingTypeId: row['damage_type_id'] as int,
            defendingTypeId: row['target_type_id'] as int,
            // PokeAPI lo envía en porcentaje: 200 = ×2, 50 = ×0.5, 0 = ×0.
            multiplier: (row['damage_factor'] as int) / 100,
          ),
      ],
    );
  }

  final List<({int id, String name})> types;
  final List<({int attackingTypeId, int defendingTypeId, double multiplier})>
  efficacies;
}

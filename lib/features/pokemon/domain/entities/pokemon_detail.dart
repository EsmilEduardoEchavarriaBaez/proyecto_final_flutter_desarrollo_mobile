import 'pokemon.dart';

/// Todo lo que muestra la pantalla de detalle de un Pokémon.
class PokemonDetail {
  const PokemonDetail({
    required this.pokemon,
    required this.heightM,
    required this.weightKg,
    required this.eggGroups,
    required this.stats,
    required this.abilities,
    required this.evolutions,
    required this.moves,
    required this.forms,
    required this.typeMatchups,
    this.shinyImageUrl,
    this.updatedAt,
  });

  final Pokemon pokemon;
  final double heightM;
  final double weightKg;
  final List<String> eggGroups;

  /// En el orden de PokeAPI: hp, attack, defense, special-attack,
  /// special-defense, speed.
  final List<PokemonStat> stats;
  final List<PokemonAbility> abilities;

  /// Toda la cadena evolutiva a la que pertenece el Pokémon, incluidas las
  /// ramas (Eevee tiene ocho). Vacía si no evoluciona.
  final List<PokemonEvolution> evolutions;
  final List<PokemonMove> moves;

  /// Variantes de la especie (formas regionales, megaevoluciones...). La
  /// forma por defecto está incluida, con `isDefault` en `true`.
  final List<PokemonForm> forms;

  /// Tipo atacante → multiplicador de daño que recibe este Pokémon. Incluye
  /// los 18 tipos; los que valen 1 no son ni debilidad ni resistencia.
  final Map<String, double> typeMatchups;

  /// Imagen shiny (RF-DET-09); `null` si PokeAPI no tiene.
  final String? shinyImageUrl;

  /// Cuándo se descargó este detalle por última vez (vigencia, P-06).
  final DateTime? updatedAt;

  int get baseTotal => stats.fold(0, (sum, stat) => sum + stat.baseValue);
}

class PokemonStat {
  const PokemonStat({required this.name, required this.baseValue});
  final String
  name; // hp, attack, defense, special-attack, special-defense, speed
  final int baseValue;
}

class PokemonAbility {
  const PokemonAbility({
    required this.name,
    required this.isHidden,
    this.effectSummary,
  });
  final String name;
  final bool isHidden;

  /// Efecto resumido, de 160 caracteres como máximo (RF-DET-03).
  final String? effectSummary;
}

class PokemonEvolution {
  const PokemonEvolution({
    required this.fromId,
    required this.toId,
    required this.trigger,
    this.minLevel,
    this.fromName,
    this.toName,
    this.item,
  });
  final int fromId;
  final int toId;

  /// Disparador principal: level-up, use-item, trade, happiness, time-of-day
  /// u otro nombre de PokeAPI.
  final String trigger;
  final int? minLevel;
  final String? fromName;
  final String? toName;

  /// Objeto necesario (`fire-stone`...), si el disparador es un objeto.
  final String? item;
}

class PokemonMove {
  const PokemonMove({
    required this.name,
    required this.versionGroup,
    required this.learnMethod,
    this.levelLearned,
  });
  final String name;
  final String versionGroup;
  final String learnMethod; // level-up, machine, tutor, egg

  /// Nivel en que lo aprende por `level-up` (0 = al evolucionar); `null` con
  /// los demás métodos.
  final int? levelLearned;
}

class PokemonForm {
  const PokemonForm({
    required this.name,
    required this.types,
    this.imageUrl,
    this.isDefault = false,
    this.shinyImageUrl,
    this.moves = const [],
  });
  final String name; // charizard-mega-x, raichu-alola...
  final List<String> types;
  final String? imageUrl;
  final bool isDefault;
  final String? shinyImageUrl;

  /// Movimientos propios de esta variante (vacío en la forma por defecto, que
  /// usa [PokemonDetail.moves]).
  final List<PokemonMove> moves;
}

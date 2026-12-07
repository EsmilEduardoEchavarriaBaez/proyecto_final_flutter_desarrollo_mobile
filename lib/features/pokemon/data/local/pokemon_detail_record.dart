import '../../../../core/database/app_database.dart';
import 'pokemon_local_datasource.dart';

/// Detalle de un Pokémon tal como se lee de la base local: filas de Drift ya
/// unidas con sus nombres. `PokemonDetailMapper.toEntity` lo convierte en la
/// entidad del dominio.
class PokemonDetailRecord {
  const PokemonDetailRecord({
    required this.pokemon,
    required this.stats,
    required this.abilities,
    required this.moves,
    required this.eggGroups,
    required this.evolutions,
    required this.forms,
    required this.typeMatchups,
    required this.updatedAt,
  });

  final PokemonWithTypes pokemon;
  final List<StatRow> stats;
  final List<({PokemonAbilityRow link, AbilityRow ability})> abilities;
  final List<({PokemonMoveRow link, String name})> moves;
  final List<String> eggGroups;

  /// Aristas de toda la cadena evolutiva del Pokémon, con los nombres de
  /// ambos extremos.
  final List<({EvolutionRow edge, String fromName, String toName})> evolutions;
  final List<
    ({
      FormRow form,
      List<String> types,
      List<({FormMoveRow link, String name})> moves,
    })
  >
  forms;

  /// Una entrada por cada combinación de tipo atacante y tipo del Pokémon.
  /// El multiplicador final se calcula en el mapper.
  final List<({String attackingType, int defendingTypeId, double multiplier})>
  typeMatchups;

  /// Última descarga exitosa del detalle.
  final DateTime? updatedAt;
}

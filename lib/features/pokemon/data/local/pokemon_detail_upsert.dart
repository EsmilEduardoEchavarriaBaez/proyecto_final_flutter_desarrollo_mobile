import '../../../../core/database/app_database.dart';
import 'pokemon_upsert.dart';

/// Detalle de un Pokémon listo para guardar en Drift: una entrada por tabla.
///
/// Lo arma `PokemonDetailMapper` a partir del DTO y lo guarda
/// `PokemonLocalDataSource.saveDetail` en una sola transacción.
class PokemonDetailUpsert {
  const PokemonDetailUpsert({
    required this.pokemon,
    required this.stats,
    required this.abilities,
    required this.pokemonAbilities,
    required this.moves,
    required this.pokemonMoves,
    required this.eggGroups,
    required this.pokemonEggGroups,
    required this.evolutionChainIds,
    required this.evolutions,
    required this.forms,
  });

  /// Fila del catálogo con sus tipos: el detalle también la actualiza.
  final PokemonUpsert pokemon;

  final List<StatTableCompanion> stats;
  final List<AbilityTableCompanion> abilities;
  final List<PokemonAbilityTableCompanion> pokemonAbilities;
  final List<MoveTableCompanion> moves;

  /// Sin claves repetidas: PokeAPI a veces envía el mismo movimiento dos
  /// veces para un mismo version group y método, con niveles distintos.
  final List<PokemonMoveTableCompanion> pokemonMoves;
  final List<EggGroupTableCompanion> eggGroups;
  final List<PokemonEggGroupTableCompanion> pokemonEggGroups;

  /// Ids de todas las especies de la cadena evolutiva. Sus aristas se
  /// reemplazan completas en cada guardado.
  final List<int> evolutionChainIds;

  /// Aristas de la cadena (de → a). Solo se guardan las que unen Pokémon que
  /// ya están en el catálogo local (llave foránea).
  final List<EvolutionTableCompanion> evolutions;
  final List<FormUpsert> forms;

  int get pokemonId => pokemon.pokemon.id.value;
}

/// Una variante de la especie con sus tipos y movimientos propios (RF-DET-08).
class FormUpsert {
  const FormUpsert({
    required this.form,
    required this.types,
    this.moves = const [],
  });

  final FormTableCompanion form;
  final List<({int id, String name})> types;
  final List<FormMoveTableCompanion> moves;
}

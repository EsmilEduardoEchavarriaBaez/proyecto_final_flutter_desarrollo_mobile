/// Consultas GraphQL a PokeAPI (esquema `v1beta2`).
///
/// Solo se piden los campos que la app guarda. Las imágenes se leen con
/// `sprites(path: ...)`: así llega solo la URL necesaria y no el JSON completo
/// de sprites, que pesa varios kilobytes por Pokémon.
library;

/// URLs de imagen que usa la app: ilustración oficial y sprite frontal, en
/// versión normal y shiny.
const String _spritesFragment = r'''
fragment Sprites on pokemonsprites {
  artwork: sprites(path: "other.official-artwork.front_default")
  artworkShiny: sprites(path: "other.official-artwork.front_shiny")
  front: sprites(path: "front_default")
  frontShiny: sprites(path: "front_shiny")
}
''';

/// Campos de movimiento compartidos entre la forma base y sus variantes.
const String _moveEntryFragment = r'''
fragment MoveEntry on pokemonmove {
  level
  move { id name }
  movelearnmethod { name }
  versiongroup { name }
}
''';

/// Una página del catálogo de Pokémon.
///
/// - `limit` y `offset` hacen la paginación.
/// - `order_by` fija el orden, para que las páginas no se solapen.
/// - `is_default` deja solo la forma base de cada especie.
/// - Se piden altura, peso y estadísticas para poder ordenar por total base y
///   filtrar sin red (RF-FIL-03).
const String pokemonPageQuery =
    r'''
query PokemonPage($limit: Int!, $offset: Int!) {
  pokemon(
    limit: $limit
    offset: $offset
    order_by: {id: asc}
    where: {is_default: {_eq: true}}
  ) {
    id
    name
    pokemon_species_id
    height
    weight
    pokemonstats { base_stat }
    pokemontypes(order_by: {slot: asc}) {
      slot
      type {
        id
        name
      }
    }
    pokemonsprites { ...Sprites }
  }
}
''' +
    _spritesFragment;

/// Todo lo que muestra el detalle de un Pokémon (RF-DET-01 a RF-DET-09), en
/// una sola petición:
///
/// - identidad, altura, peso, tipos, estadísticas e imágenes;
/// - habilidades con su efecto: el texto en español (`language_id` 7) y, si no
///   existe, el resumen en inglés (`language_id` 9);
/// - movimientos de todos los version groups, con método y nivel;
/// - grupos huevo, cadena evolutiva completa y variantes de la especie
///   (formas regionales, megaevoluciones...).
const String pokemonDetailQuery =
    r'''
query PokemonDetail($id: Int!) {
  pokemon(where: {id: {_eq: $id}}) {
    id
    name
    height
    weight
    pokemon_species_id
    pokemontypes(order_by: {slot: asc}) { slot type { id name } }
    pokemonstats(order_by: {stat_id: asc}) { base_stat stat { name } }
    pokemonsprites { ...Sprites }
    pokemonabilities(order_by: {slot: asc}) {
      slot
      is_hidden
      ability {
        id
        name
        abilityeffecttexts(where: {language_id: {_eq: 9}}) { short_effect }
        abilityflavortexts(
          where: {language_id: {_eq: 7}}
          order_by: {version_group_id: desc}
          limit: 1
        ) { flavor_text }
      }
    }
    pokemonmoves(order_by: [{version_group_id: asc}, {level: asc}]) {
      ...MoveEntry
    }
    pokemonspecy {
      pokemonegggroups { egggroup { id name } }
      evolutionchain {
        pokemonspecies(order_by: {id: asc}) {
          id
          name
          evolves_from_species_id
          pokemonevolutions(order_by: {id: asc}) {
            min_level
            min_happiness
            time_of_day
            evolutiontrigger { name }
            item { name }
          }
        }
      }
      pokemons(order_by: {id: asc}) {
        id
        name
        is_default
        pokemontypes(order_by: {slot: asc}) { slot type { id name } }
        pokemonsprites { ...Sprites }
        pokemonmoves(order_by: [{version_group_id: asc}, {level: asc}]) {
          ...MoveEntry
        }
      }
    }
  }
}
''' +
    _spritesFragment +
    _moveEntryFragment;

/// Tabla de efectividad entre tipos: 18 × 18 multiplicadores (RF-DET-06).
///
/// No cambia entre sincronizaciones, por eso se descarga una sola vez.
const String typeChartQuery = r'''
query TypeChart {
  type(order_by: {id: asc}) {
    id
    name
  }
  typeefficacy(order_by: [{damage_type_id: asc}, {target_type_id: asc}]) {
    damage_type_id
    target_type_id
    damage_factor
  }
}
''';

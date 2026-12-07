import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../local/pokemon_detail_record.dart';
import '../local/pokemon_detail_upsert.dart';
import '../remote/dto/pokemon_detail_dto.dart';
import 'pokemon_mapper.dart';

/// Convierte el detalle de un Pokémon entre los modelos de cada capa:
///
/// `PokemonDetailDto` (API) → `PokemonDetailUpsert` (base local)
/// `PokemonDetailRecord` (base local) → `PokemonDetail` (dominio)
///
/// Aquí se toman las decisiones sobre los datos crudos de PokeAPI: qué texto
/// resume una habilidad, cuál es el disparador principal de una evolución y
/// cuánto daño recibe el Pokémon de cada tipo.
class PokemonDetailMapper {
  /// Largo máximo del efecto resumido de una habilidad (RF-DET-03).
  static const int maxEffectLength = 160;

  /// Orden en que se muestran las estadísticas.
  static const List<String> _statOrder = [
    'hp',
    'attack',
    'defense',
    'special-attack',
    'special-defense',
    'speed',
  ];

  // ---------------------------------------------------------------------------
  // API → base local
  // ---------------------------------------------------------------------------

  static PokemonDetailUpsert toUpsert(PokemonDetailDto dto) {
    final id = dto.pokemon.id;

    return PokemonDetailUpsert(
      pokemon: PokemonMapper.toUpsert(dto.pokemon),
      stats: [
        for (final stat in dto.stats)
          StatTableCompanion.insert(
            pokemonId: id,
            statName: stat.name,
            baseValue: stat.baseValue,
          ),
      ],
      abilities: [
        for (final ability in dto.abilities)
          AbilityTableCompanion.insert(
            id: Value(ability.id),
            name: ability.name,
            effectSummary: Value(
              summarizeEffect(
                spanish: ability.spanishText,
                english: ability.englishShortEffect,
              ),
            ),
          ),
      ],
      pokemonAbilities: [
        // Una misma habilidad no puede repetirse para el Pokémon (llave
        // primaria): se queda la del primer slot.
        for (final ability in _uniqueBy(dto.abilities, (a) => a.id))
          PokemonAbilityTableCompanion.insert(
            pokemonId: id,
            abilityId: ability.id,
            slot: ability.slot,
            isHidden: Value(ability.isHidden),
          ),
      ],
      moves: [
        for (final move in _uniqueBy([
          ...dto.moves,
          for (final variety in dto.varieties)
            if (!variety.isDefault) ...variety.moves,
        ], (m) => m.id))
          MoveTableCompanion.insert(id: Value(move.id), name: move.name),
      ],
      pokemonMoves: [
        // PokeAPI repite a veces un movimiento en el mismo version group y
        // método con otro nivel (ember en red-blue: niveles 1 y 9). La llave
        // primaria no lo permite: se queda el primero, que es el de menor
        // nivel porque la consulta ordena por nivel.
        for (final move in _uniqueBy(
          dto.moves,
          (m) => (m.id, m.versionGroup, m.learnMethod),
        ))
          PokemonMoveTableCompanion.insert(
            pokemonId: id,
            moveId: move.id,
            versionGroup: move.versionGroup,
            learnMethod: move.learnMethod,
            levelLearned: Value(
              move.learnMethod == 'level-up' ? move.level : null,
            ),
          ),
      ],
      eggGroups: [
        for (final group in dto.eggGroups)
          EggGroupTableCompanion.insert(id: Value(group.id), name: group.name),
      ],
      pokemonEggGroups: [
        for (final group in dto.eggGroups)
          PokemonEggGroupTableCompanion.insert(
            pokemonId: id,
            eggGroupId: group.id,
          ),
      ],
      evolutionChainIds: [for (final species in dto.evolutionChain) species.id],
      evolutions: [
        // En PokeAPI el Pokémon por defecto de cada especie tiene el mismo id
        // que la especie, así que los ids de la cadena sirven como ids de
        // `pokemon_table`.
        for (final species in dto.evolutionChain)
          if (species.evolvesFromId case final fromId?)
            _evolutionRow(fromId, species),
      ],
      forms: [
        for (final variety in dto.varieties)
          FormUpsert(
            form: FormTableCompanion.insert(
              id: Value(variety.id),
              pokemonId: id,
              name: variety.name,
              imageUrl: Value(variety.imageUrl),
              shinyImageUrl: Value(variety.shinyImageUrl),
              isDefault: Value(variety.isDefault),
            ),
            types: [
              for (final type in variety.types) (id: type.id, name: type.name),
            ],
            // La forma por defecto usa `pokemon_move_table` para no duplicar filas.
            moves: variety.isDefault
                ? const []
                : [
                    for (final move in _uniqueBy(
                      variety.moves,
                      (m) => (m.id, m.versionGroup, m.learnMethod),
                    ))
                      FormMoveTableCompanion.insert(
                        formId: variety.id,
                        moveId: move.id,
                        versionGroup: move.versionGroup,
                        learnMethod: move.learnMethod,
                        levelLearned: Value(
                          move.learnMethod == 'level-up' ? move.level : null,
                        ),
                      ),
                  ],
          ),
      ],
    );
  }

  static EvolutionTableCompanion _evolutionRow(
    int fromId,
    EvolutionSpeciesDto species,
  ) {
    final method = mainEvolutionMethod(species.methods);
    return EvolutionTableCompanion.insert(
      fromPokemonId: fromId,
      toPokemonId: species.id,
      trigger: method.trigger,
      minLevel: Value(method.minLevel),
      item: Value(method.item),
    );
  }

  /// Elige el disparador principal entre las formas de evolucionar
  /// (RF-DET-04).
  ///
  /// Una especie puede tener varias según el juego. Se prioriza, en este
  /// orden: subir a un nivel concreto, usar un objeto, intercambio, amistad y
  /// hora del día. Amistad y hora no son disparadores en PokeAPI (son
  /// condiciones de `level-up`), pero se muestran como tales.
  static ({String trigger, int? minLevel, String? item}) mainEvolutionMethod(
    List<EvolutionMethodDto> methods,
  ) {
    for (final method in methods) {
      if (method.trigger == 'level-up' && method.minLevel != null) {
        return (trigger: 'level-up', minLevel: method.minLevel, item: null);
      }
    }
    for (final method in methods) {
      if (method.trigger == 'use-item') {
        return (trigger: 'use-item', minLevel: null, item: method.item);
      }
    }
    for (final method in methods) {
      if (method.trigger == 'trade') {
        return (trigger: 'trade', minLevel: null, item: method.item);
      }
    }
    for (final method in methods) {
      if (method.minHappiness != null) {
        return (trigger: 'happiness', minLevel: null, item: null);
      }
    }
    for (final method in methods) {
      if (method.timeOfDay.isNotEmpty) {
        return (trigger: 'time-of-day', minLevel: null, item: null);
      }
    }
    if (methods.isEmpty) return (trigger: 'other', minLevel: null, item: null);
    return (trigger: methods.first.trigger, minLevel: null, item: null);
  }

  /// Efecto resumido de una habilidad: el texto en español si existe y, si
  /// no, el resumen en inglés. Se unen los saltos de línea que trae PokeAPI y
  /// se recorta a [maxEffectLength] caracteres sin partir palabras.
  static String? summarizeEffect({String? spanish, String? english}) {
    final text = (spanish ?? english)?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text == null || text.isEmpty) return null;
    if (text.length <= maxEffectLength) return text;

    final cut = text.substring(0, maxEffectLength - 1);
    final lastSpace = cut.lastIndexOf(' ');
    final words = lastSpace > 0 ? cut.substring(0, lastSpace) : cut;
    return '${words.trimRight()}…';
  }

  /// Tabla de tipos de la API → filas de Drift.
  static ({
    List<TypeTableCompanion> types,
    List<TypeMatchupTableCompanion> matchups,
  })
  typeChartToRows(TypeChartDto dto) {
    return (
      types: [
        for (final type in dto.types)
          TypeTableCompanion.insert(id: Value(type.id), name: type.name),
      ],
      matchups: [
        for (final efficacy in dto.efficacies)
          TypeMatchupTableCompanion.insert(
            attackingTypeId: efficacy.attackingTypeId,
            defendingTypeId: efficacy.defendingTypeId,
            multiplier: efficacy.multiplier,
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Base local → dominio
  // ---------------------------------------------------------------------------

  static PokemonDetail toEntity(PokemonDetailRecord record) {
    final row = record.pokemon.row;
    final defaultForm = record.forms
        .where((form) => form.form.id == row.id)
        .firstOrNull;

    return PokemonDetail(
      pokemon: PokemonMapper.toEntity(row, record.pokemon.types),
      // PokeAPI usa decímetros y hectogramos.
      heightM: row.heightDm / 10,
      weightKg: row.weightHg / 10,
      eggGroups: record.eggGroups,
      stats: [
        for (final stat in _sortedStats(record.stats))
          PokemonStat(name: stat.statName, baseValue: stat.baseValue),
      ],
      abilities: [
        for (final item in record.abilities)
          PokemonAbility(
            name: item.ability.name,
            isHidden: item.link.isHidden,
            effectSummary: item.ability.effectSummary,
          ),
      ],
      evolutions: [
        for (final item in record.evolutions)
          PokemonEvolution(
            fromId: item.edge.fromPokemonId,
            toId: item.edge.toPokemonId,
            trigger: item.edge.trigger,
            minLevel: item.edge.minLevel,
            item: item.edge.item,
            fromName: item.fromName,
            toName: item.toName,
          ),
      ],
      moves: [
        for (final item in record.moves)
          PokemonMove(
            name: item.name,
            versionGroup: item.link.versionGroup,
            learnMethod: item.link.learnMethod,
            levelLearned: item.link.levelLearned,
          ),
      ],
      forms: [
        for (final item in record.forms)
          PokemonForm(
            name: item.form.name,
            types: item.types,
            imageUrl: item.form.imageUrl,
            shinyImageUrl: item.form.shinyImageUrl,
            isDefault: item.form.isDefault,
            moves: [
              for (final move in item.moves)
                PokemonMove(
                  name: move.name,
                  versionGroup: move.link.versionGroup,
                  learnMethod: move.link.learnMethod,
                  levelLearned: move.link.levelLearned,
                ),
            ],
          ),
      ],
      typeMatchups: combineMatchups(record.typeMatchups),
      shinyImageUrl: defaultForm?.form.shinyImageUrl,
      updatedAt: record.updatedAt,
    );
  }

  /// Daño que recibe el Pokémon de cada tipo atacante (RF-DET-06): el
  /// producto de los multiplicadores contra cada uno de sus tipos. Fuego
  /// contra Planta/Veneno: ×2 × ×1 = ×2; Tierra contra Fuego/Volador:
  /// ×2 × ×0 = ×0.
  static Map<String, double> combineMatchups(
    List<({String attackingType, int defendingTypeId, double multiplier})> rows,
  ) {
    final result = <String, double>{};
    for (final row in rows) {
      result[row.attackingType] =
          (result[row.attackingType] ?? 1) * row.multiplier;
    }
    return result;
  }

  static List<StatRow> _sortedStats(List<StatRow> stats) {
    int position(StatRow stat) {
      final index = _statOrder.indexOf(stat.statName);
      return index == -1 ? _statOrder.length : index;
    }

    return [...stats]..sort((a, b) => position(a).compareTo(position(b)));
  }

  /// Deja el primer elemento de cada clave, conservando el orden.
  static List<T> _uniqueBy<T>(List<T> items, Object? Function(T) keyOf) {
    final seen = <Object?>{};
    return [
      for (final item in items)
        if (seen.add(keyOf(item))) item,
    ];
  }
}

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/filter/pokemon_filter_rules.dart' as filter_rules;
import '../local/pokemon_upsert.dart';
import '../remote/dto/pokemon_dto.dart';

/// Convierte un Pokémon entre los modelos de cada capa:
///
/// `PokemonDto` (API) → `PokemonUpsert` (base local)
/// `PokemonRow` + tipos (base local) → `Pokemon` (dominio)
class PokemonMapper {
  /// Generación a la que pertenece un número de Pokédex nacional.
  ///
  /// Delega en la regla del dominio ([filter_rules.generationOf]) para
  /// mantener una sola fuente de verdad.
  static int generationOf(int dexNumber) =>
      filter_rules.generationOf(dexNumber);

  /// DTO de la API → fila y tipos listos para guardar en Drift.
  static PokemonUpsert toUpsert(PokemonDto dto) {
    return PokemonUpsert(
      pokemon: PokemonTableCompanion(
        id: Value(dto.id),
        dexNumber: Value(dto.dexNumber),
        name: Value(dto.name),
        generation: Value(generationOf(dto.dexNumber)),
        baseTotal: Value(dto.baseTotal),
        heightDm: Value(dto.heightDm),
        weightHg: Value(dto.weightHg),
        imageUrl: Value(dto.imageUrl),
        updatedAt: Value(DateTime.now()),
      ),
      types: [for (final type in dto.types) (id: type.id, name: type.name)],
    );
  }

  /// Fila de Drift + nombres de sus tipos → entidad del dominio.
  static Pokemon toEntity(PokemonRow row, List<String> types) {
    return Pokemon(
      id: row.id,
      dexNumber: row.dexNumber,
      name: row.name,
      types: types,
      imageUrl: row.imageUrl,
      baseTotal: row.baseTotal,
    );
  }
}

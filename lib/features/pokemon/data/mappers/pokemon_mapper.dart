import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon.dart';
import '../local/pokemon_upsert.dart';
import '../remote/dto/pokemon_dto.dart';

/// Convierte un Pokémon entre los modelos de cada capa:
///
/// `PokemonDto` (API) → `PokemonUpsert` (base local)
/// `PokemonRow` + tipos (base local) → `Pokemon` (dominio)
class PokemonMapper {
  /// Último número de Pokédex nacional de cada generación (1 a 9).
  static const List<int> _lastDexOfGeneration = [
    151,
    251,
    386,
    493,
    649,
    721,
    809,
    905,
    1025,
  ];

  /// Generación a la que pertenece un número de Pokédex nacional.
  ///
  /// Se calcula aquí en lugar de pedirla a la API: así la consulta es más
  /// liviana y el filtro por generación funciona sin red. Un número mayor al
  /// último conocido se asigna a la última generación.
  static int generationOf(int dexNumber) {
    for (var i = 0; i < _lastDexOfGeneration.length; i++) {
      if (dexNumber <= _lastDexOfGeneration[i]) return i + 1;
    }
    return _lastDexOfGeneration.length;
  }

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

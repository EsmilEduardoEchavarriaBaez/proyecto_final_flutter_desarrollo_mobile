import '../../../../core/database/app_database.dart';

/// Un Pokémon listo para guardar: su fila y sus tipos.

class PokemonUpsert {
  const PokemonUpsert({required this.pokemon, required this.types});

  final PokemonTableCompanion pokemon;

  final List<({int id, String name})> types;
}

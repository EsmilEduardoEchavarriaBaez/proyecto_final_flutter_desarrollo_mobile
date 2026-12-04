import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon_detail.dart';
import '../../pokemon_dependencies.dart';

/// Detalle de un Pokémon leído de la base local. Devuelve `null` si todavía
/// no se ha descargado (lo resuelve el TODO 2.A3 de la capa data).
final pokemonDetailProvider = StreamProvider.family<PokemonDetail?, int>((
    ref,
    id,
    ) {
  return ref.watch(pokemonRepositoryProvider).watchDetail(id);
});
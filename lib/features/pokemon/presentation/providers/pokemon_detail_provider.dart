import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon_detail.dart';
import '../../pokemon_dependencies.dart';

/// Detalle de un Pokémon observado desde la base local. Si todavía no está
/// descargado o perdió vigencia, el repositorio lo pide a PokeAPI en segundo
/// plano y lo emite al guardarlo.
final pokemonDetailProvider = StreamProvider.family<PokemonDetail?, int>((
  ref,
  id,
) {
  return ref.watch(pokemonRepositoryProvider).watchDetail(id);
}, retry: (retryCount, error) => null);

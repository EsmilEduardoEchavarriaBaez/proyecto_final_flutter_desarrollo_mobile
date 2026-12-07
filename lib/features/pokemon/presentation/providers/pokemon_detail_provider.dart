import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon_detail.dart';
import '../../pokemon_dependencies.dart';

/// Detalle de un Pokémon observado desde la base local. Si todavía no está
/// descargado o perdió vigencia, el repositorio lo pide a PokeAPI en segundo
/// plano y lo emite al guardarlo.
///
/// Es `autoDispose` para que, al salir y volver a entrar tras recuperar la
/// conexión (o después de un error), vuelva a intentar la descarga en lugar de
/// quedarse atascado en un estado vacío o fallido anterior.
final pokemonDetailProvider = StreamProvider.autoDispose
    .family<PokemonDetail?, int>((ref, id) {
      return ref.watch(pokemonRepositoryProvider).watchDetail(id);
    }, retry: (retryCount, error) => null);

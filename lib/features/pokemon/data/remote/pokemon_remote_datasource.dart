import 'dart:isolate';

import 'package:graphql/client.dart';

import '../../../../core/error/failures.dart';
import 'dto/pokemon_detail_dto.dart';
import 'dto/pokemon_dto.dart';
import 'pokeapi_query.dart';
import 'pokemon_queries.dart';

/// Acceso a PokeAPI por GraphQL.
///
/// Es la única clase de la funcionalidad que hace peticiones de red. Cada
/// método lanza un [Failure] si la petición falla o la respuesta no es válida
/// (ver `runPokeApiQuery`). El parseo JSON → DTO se ejecuta en un isolate en
/// segundo plano (`Isolate.run`) para no bloquear la interfaz (`RNF-REN-03`).
class PokemonRemoteDataSource {
  PokemonRemoteDataSource(this._client, {bool Function()? isOutageSimulated})
    : _isOutageSimulated = isOutageSimulated ?? (() => false);

  final GraphQLClient _client;

  /// Devuelve `true` cuando la prueba PA-08 simula que la API está caída.
  final bool Function() _isOutageSimulated;

  /// Pide una página del catálogo: [limit] Pokémon a partir de [offset].
  Future<List<PokemonDto>> fetchPage({
    required int limit,
    required int offset,
  }) async {
    const label = 'PokemonPage';
    final data = await runPokeApiQuery(
      _client,
      document: pokemonPageQuery,
      label: label,
      variables: {'limit': limit, 'offset': offset},
      isOutageSimulated: _isOutageSimulated,
    );
    return parseResponseAsync(
      label,
      () => Isolate.run(() => _parsePokemonPage(data)),
    );
  }

  /// Pide el detalle completo de un Pokémon. Devuelve `null` si PokeAPI no
  /// tiene un Pokémon con ese [id].
  Future<PokemonDetailDto?> fetchDetail(int id) async {
    const label = 'PokemonDetail';
    final data = await runPokeApiQuery(
      _client,
      document: pokemonDetailQuery,
      label: label,
      variables: {'id': id},
      isOutageSimulated: _isOutageSimulated,
    );
    return parseResponseAsync(
      label,
      () => Isolate.run(() => _parsePokemonDetail(data)),
    );
  }

  /// Pide la tabla de efectividad entre tipos.
  Future<TypeChartDto> fetchTypeChart() async {
    const label = 'TypeChart';
    final data = await runPokeApiQuery(
      _client,
      document: typeChartQuery,
      label: label,
      isOutageSimulated: _isOutageSimulated,
    );
    return parseResponseAsync(
      label,
      () => Isolate.run(() => TypeChartDto.fromJson(data)),
    );
  }
}

List<PokemonDto> _parsePokemonPage(Map<String, dynamic> data) {
  return [
    for (final row in data['pokemon'] as List<dynamic>)
      PokemonDto.fromJson(row as Map<String, dynamic>),
  ];
}

PokemonDetailDto? _parsePokemonDetail(Map<String, dynamic> data) {
  final rows = data['pokemon'] as List<dynamic>;
  if (rows.isEmpty) return null;
  return PokemonDetailDto.fromJson(rows.first as Map<String, dynamic>);
}

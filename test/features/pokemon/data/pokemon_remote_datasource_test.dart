import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/pokemon_remote_datasource.dart';

import '../../../helpers/pokeapi_fixtures.dart';

/// Crea el datasource con un servidor HTTP simulado: [handler] decide qué
/// responde «PokeAPI» a cada petición.
PokemonRemoteDataSource dataSourceWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  final client = GraphQLClient(
    link: HttpLink(
      'https://pokeapi.test/graphql',
      httpClient: MockClient(handler),
    ),
    cache: GraphQLCache(),
    queryRequestTimeout: const Duration(milliseconds: 100),
  );
  return PokemonRemoteDataSource(client);
}

http.Response jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test('envía limit y offset, y convierte la respuesta en DTOs', () async {
    late Map<String, dynamic> sentVariables;
    final dataSource = dataSourceWith((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      sentVariables = body['variables'] as Map<String, dynamic>;
      return jsonResponse({
        'data': {
          'pokemon': [
            {
              'id': 1,
              'name': 'bulbasaur',
              'pokemon_species_id': 1,
              'pokemontypes': [
                {
                  'slot': 1,
                  'type': {'id': 12, 'name': 'grass'},
                },
              ],
              'pokemonsprites': <dynamic>[],
            },
          ],
        },
      });
    });

    final page = await dataSource.fetchPage(limit: 50, offset: 100);

    expect(sentVariables, {'limit': 50, 'offset': 100});
    expect(page.single.name, 'bulbasaur');
    expect(page.single.types.map((t) => t.name).toList(), ['grass']);
  });

  test('sin conexión lanza NetworkFailure', () {
    final dataSource = dataSourceWith(
      (request) async => throw const SocketException('Failed host lookup'),
    );

    expect(
      dataSource.fetchPage(limit: 50, offset: 0),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('si el servidor no responde a tiempo lanza TimeoutFailure', () {
    final dataSource = dataSourceWith((request) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return jsonResponse({'data': <String, dynamic>{}});
    });

    expect(
      dataSource.fetchPage(limit: 50, offset: 0),
      throwsA(isA<TimeoutFailure>()),
    );
  });

  test('HTTP 429 lanza RateLimitFailure', () {
    final dataSource = dataSourceWith(
      (request) async => jsonResponse({'error': 'too many'}, status: 429),
    );

    expect(
      dataSource.fetchPage(limit: 50, offset: 0),
      throwsA(isA<RateLimitFailure>()),
    );
  });

  test('HTTP 500 lanza ServerFailure', () {
    final dataSource = dataSourceWith(
      (request) async => jsonResponse({'error': 'boom'}, status: 500),
    );

    expect(
      dataSource.fetchPage(limit: 50, offset: 0),
      throwsA(isA<ServerFailure>()),
    );
  });

  group('errores de GraphQL (RNF-RES-05)', () {
    test('una consulta rechazada lanza GraphQLFailure no parcial', () {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse({
          'errors': [
            {
              'message':
                  "field 'pokemon_v2_pokemon' not found in type: 'query_root'",
            },
          ],
        }),
      );

      expect(
        dataSource.fetchPage(limit: 50, offset: 0),
        throwsA(
          isA<GraphQLFailure>().having((f) => f.partial, 'partial', isFalse),
        ),
      );
    });

    test('datos con errores (respuesta parcial) no se aceptan', () {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse({
          'data': {'pokemon': <dynamic>[]},
          'errors': [
            {'message': 'timeout leyendo pokemonmoves'},
          ],
        }),
      );

      expect(
        dataSource.fetchPage(limit: 50, offset: 0),
        throwsA(
          isA<GraphQLFailure>().having((f) => f.partial, 'partial', isTrue),
        ),
      );
    });

    test('una respuesta sin la lista esperada no cuenta como página vacía', () {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse({'data': <String, dynamic>{}}),
      );

      expect(
        dataSource.fetchPage(limit: 50, offset: 0),
        throwsA(isA<GraphQLFailure>()),
      );
    });

    test('un campo con otro tipo se trata como respuesta inválida', () {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse({
          'data': {
            'pokemon': [
              {'id': 'uno', 'name': 'bulbasaur'},
            ],
          },
        }),
      );

      expect(
        dataSource.fetchPage(limit: 50, offset: 0),
        throwsA(isA<GraphQLFailure>()),
      );
    });
  });

  test('con la caída simulada (PA-08) falla sin hacer peticiones', () async {
    var requests = 0;
    final client = GraphQLClient(
      link: HttpLink(
        'https://pokeapi.test/graphql',
        httpClient: MockClient((request) async {
          requests++;
          return jsonResponse({'data': <String, dynamic>{}});
        }),
      ),
      cache: GraphQLCache(),
    );
    final dataSource = PokemonRemoteDataSource(
      client,
      isOutageSimulated: () => true,
    );

    await expectLater(
      dataSource.fetchDetail(25),
      throwsA(isA<ServerFailure>()),
    );
    expect(requests, 0);
  });

  group('detalle', () {
    test('envía el id y convierte la respuesta real de PokeAPI', () async {
      late Map<String, dynamic> sentVariables;
      final dataSource = dataSourceWith((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        sentVariables = body['variables'] as Map<String, dynamic>;
        return jsonResponse(pokeapiFixture('detail_charizard.json'));
      });

      final detail = await dataSource.fetchDetail(6);

      expect(sentVariables, {'id': 6});
      expect(detail!.pokemon.name, 'charizard');
      expect(detail.pokemon.types.map((t) => t.name), ['fire', 'flying']);
      expect(detail.stats.map((s) => s.name), [
        'hp',
        'attack',
        'defense',
        'special-attack',
        'special-defense',
        'speed',
      ]);
      expect(detail.pokemon.baseTotal, 534);
      expect(detail.abilities.map((a) => a.name), ['blaze', 'solar-power']);
      expect(detail.abilities.last.isHidden, isTrue);
      expect(detail.eggGroups.map((g) => g.name), ['monster', 'dragon']);
      expect(detail.evolutionChain.map((s) => s.name), [
        'charmander',
        'charmeleon',
        'charizard',
      ]);
      expect(detail.varieties.map((v) => v.name), [
        'charizard',
        'charizard-mega-x',
        'charizard-mega-y',
        'charizard-gmax',
      ]);
      expect(detail.shinyImageUrl, endsWith('/official-artwork/shiny/6.png'));
    });

    test('devuelve null si PokeAPI no tiene ese Pokémon', () async {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse({
          'data': {'pokemon': <dynamic>[]},
        }),
      );

      expect(await dataSource.fetchDetail(99999), isNull);
    });

    test('lee la tabla de tipos: 18 × 18 multiplicadores', () async {
      final dataSource = dataSourceWith(
        (request) async => jsonResponse(pokeapiFixture('type_chart.json')),
      );

      final chart = await dataSource.fetchTypeChart();

      expect(chart.efficacies, hasLength(324));
      // Fuego contra Planta: ×2 (PokeAPI lo envía como 200).
      final fire = chart.types.firstWhere((t) => t.name == 'fire').id;
      final grass = chart.types.firstWhere((t) => t.name == 'grass').id;
      expect(
        chart.efficacies
            .firstWhere(
              (e) => e.attackingTypeId == fire && e.defendingTypeId == grass,
            )
            .multiplier,
        2,
      );
    });
  });
}

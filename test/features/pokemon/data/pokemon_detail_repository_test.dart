import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_upsert.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/pokemon_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/sync/sync_coordinator.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/sync_status.dart';

import '../../../helpers/fake_pokemon_remote_datasource.dart';
import '../../../helpers/pokeapi_fixtures.dart';

/// Detalle bajo demanda (2.A3): se lee de la base local y, si falta o está
/// vencido, se pide a PokeAPI y se guarda.
void main() {
  late AppDatabase db;
  late PokemonLocalDataSource local;
  late FakeRemoteDataSource remote;
  late PokemonRepositoryImpl repository;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    local = PokemonLocalDataSource(db);
    remote = FakeRemoteDataSource()
      ..details[6] = detailFixture('charizard')
      ..details[133] = detailFixture('eevee')
      ..typeChart = typeChartFixture();
    repository = PokemonRepositoryImpl(
      local,
      remote,
      SyncCoordinator(),
      retryDelay: (_) async {},
    );

    // La cadena de Charizard ya está en el catálogo local.
    await local.upsertAll([
      for (final (id, name) in [
        (4, 'charmander'),
        (5, 'charmeleon'),
        (6, 'charizard'),
      ])
        PokemonUpsert(
          pokemon: PokemonTableCompanion.insert(
            id: Value(id),
            dexNumber: id,
            name: name,
            generation: 1,
          ),
          types: const [(id: 10, name: 'fire')],
        ),
    ]);
  });

  tearDown(() => db.close());

  /// Espera la primera emisión con datos.
  Future<PokemonDetail> firstDetail(int id) {
    return repository
        .watchDetail(id)
        .firstWhere((detail) => detail != null)
        .then((detail) => detail!);
  }

  group('sin detalle guardado', () {
    test('lo pide a PokeAPI, lo guarda y lo emite desde la base', () async {
      final detail = await firstDetail(6);

      expect(remote.requestedDetails, [6]);
      expect(detail.pokemon.name, 'charizard');
      expect(detail.pokemon.types, ['fire', 'flying']);
      expect(detail.heightM, 1.7);
      expect(detail.weightKg, 90.5);
      expect(detail.baseTotal, 534);
      expect(detail.stats.first.name, 'hp');
      expect(detail.abilities.map((a) => (a.name, a.isHidden)), [
        ('blaze', false),
        ('solar-power', true),
      ]);
      expect(detail.eggGroups, ['monster', 'dragon']);
      expect(detail.shinyImageUrl, endsWith('shiny/6.png'));
      expect(detail.updatedAt, isNotNull);
    });

    test('la cadena evolutiva llega con nombres y disparador', () async {
      final detail = await firstDetail(6);

      expect(
        [
          for (final e in detail.evolutions)
            '${e.fromName}→${e.toName} ${e.trigger} ${e.minLevel}',
        ],
        [
          'charmander→charmeleon level-up 16',
          'charmeleon→charizard level-up 36',
        ],
      );
    });

    test(
      'calcula el daño por tipo con la tabla de tipos (RF-DET-06)',
      () async {
        final matchups = (await firstDetail(6)).typeMatchups;

        // Charizard es Fuego/Volador.
        expect(matchups['rock'], 4);
        expect(matchups['water'], 2);
        expect(matchups['electric'], 2);
        expect(matchups['fire'], 0.5);
        expect(matchups['grass'], 0.25);
        expect(matchups['bug'], 0.25);
        expect(matchups['ground'], 0);
        expect(matchups['normal'], 1);
        expect(matchups, hasLength(18));
      },
    );

    test('guarda las variantes y los movimientos sin repetir', () async {
      final detail = await firstDetail(6);

      expect(detail.forms.map((f) => f.name), [
        'charizard',
        'charizard-mega-x',
        'charizard-mega-y',
        'charizard-gmax',
      ]);
      expect(detail.forms.first.isDefault, isTrue);
      expect(detail.forms[1].types, ['fire', 'dragon']);
      // La respuesta trae 10 filas; ember se repite en red-blue.
      expect(detail.moves, hasLength(9));
      // En el orden de PokeAPI: el version group más antiguo primero.
      expect(detail.moves.first.versionGroup, 'red-blue');
      expect(detail.moves.last.versionGroup, 'scarlet-violet');
    });

    test('sin conexión emite el error para que la pantalla lo muestre', () {
      remote.detailFailure = const NetworkFailure();

      expect(
        repository.watchDetail(6),
        emitsThrough(emitsError(isA<NetworkFailure>())),
      );
    });

    test('una respuesta parcial no se guarda (OF-04)', () async {
      remote.detailFailure = const GraphQLFailure(partial: true);

      await expectLater(
        repository.watchDetail(6),
        emitsThrough(emitsError(isA<GraphQLFailure>())),
      );
      expect(await local.readDetail(6), isNull);

      final metadata = await local.getSyncMetadata(
        PokemonLocalDataSource.detailResourceKey(6),
      );
      expect(metadata!.status, SyncState.failed);
    });

    test(
      'un fallo inicial no se sobrescribe con null y reabrir con red sí carga',
      () async {
        remote.detailFailure = const ServerFailure();

        final events = <Object?>[];
        final sub = repository
            .watchDetail(6)
            .listen(events.add, onError: events.add);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await sub.cancel();

        // El último evento debe ser el Failure, nunca un `null` posterior de
        // `sync_metadata_table` que tape el error y el botón «Reintentar».
        expect(events, isNotEmpty);
        expect(events.last, isA<ServerFailure>());

        // Al volver la API y volver a suscribirse, el detalle carga completo.
        remote.detailFailure = null;
        final recovered = await firstDetail(6);
        expect(recovered.pokemon.name, 'charizard');
      },
    );
  });

  group('con detalle guardado', () {
    test('si sigue vigente no vuelve a pedirlo', () async {
      await firstDetail(6);

      final again = await firstDetail(6);
      await pumpEventQueue();

      expect(again.pokemon.name, 'charizard');
      expect(remote.requestedDetails, [6]);
    });

    test('si ya es antiguo lo vuelve a pedir', () async {
      await firstDetail(6);
      await local.saveSyncMetadata(
        resourceKey: PokemonLocalDataSource.detailResourceKey(6),
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: DateTime.now().subtract(const Duration(days: 2)),
      );

      await firstDetail(6);
      await pumpEventQueue();

      expect(remote.requestedDetails, [6, 6]);
    });

    test('sin conexión sigue mostrando lo guardado, sin error', () async {
      await firstDetail(6);
      // Fecha antigua y sin milisegundos: Drift guarda las fechas en segundos.
      final lastSuccess = DateTime(2026, 1, 1, 9, 15);
      await local.saveSyncMetadata(
        resourceKey: PokemonLocalDataSource.detailResourceKey(6),
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: lastSuccess,
      );
      remote.detailFailure = const NetworkFailure();

      final events = <Object?>[];
      final subscription = repository
          .watchDetail(6)
          .listen(events.add, onError: events.add);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await subscription.cancel();

      expect(events, isNotEmpty);
      expect(events.whereType<Failure>(), isEmpty);
      expect(events.last, isA<PokemonDetail>());

      // El fallo queda registrado, pero no borra la fecha de la última
      // descarga buena.
      final metadata = await local.getSyncMetadata(
        PokemonLocalDataSource.detailResourceKey(6),
      );
      expect(metadata!.status, SyncState.failed);
      expect(metadata.lastSuccessAt, lastSuccess);
    });
  });

  test(
    'dos pantallas abiertas a la vez piden el detalle una sola vez',
    () async {
      remote.pendingDetail = Completer<void>();

      final first = firstDetail(6);
      final second = firstDetail(6);
      await pumpEventQueue();
      remote.pendingDetail!.complete();
      await Future.wait([first, second]);

      expect(remote.requestedDetails, [6]);
    },
  );

  test('la tabla de tipos se pide una sola vez', () async {
    await firstDetail(6);
    await firstDetail(133);

    expect(remote.typeChartRequests, 1);
  });

  test(
    'Eevee: solo se guardan las ramas cuyos Pokémon están en el catálogo',
    () async {
      // Solo Eevee y Vaporeon están en el catálogo local.
      await local.upsertAll([
        for (final (id, name) in [(133, 'eevee'), (134, 'vaporeon')])
          PokemonUpsert(
            pokemon: PokemonTableCompanion.insert(
              id: Value(id),
              dexNumber: id,
              name: name,
              generation: 1,
            ),
            types: const [(id: 11, name: 'water')],
          ),
      ]);

      final detail = await firstDetail(133);

      expect(detail.evolutions, hasLength(1));
      expect(detail.evolutions.single.toName, 'vaporeon');
      expect(detail.evolutions.single.item, 'water-stone');
    },
  );
}

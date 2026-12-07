import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_dto.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/favorite_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/pokemon_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/trivia_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/sync/sync_coordinator.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/trivia.dart';

import '../../../helpers/fake_pokemon_remote_datasource.dart';
import '../../../helpers/pokeapi_fixtures.dart';

class _FlakyRemoteDataSource extends FakeRemoteDataSource {
  _FlakyRemoteDataSource({super.total = 20});

  int failPageTimes = 0;
  Failure failureToThrow = const NetworkFailure();
  int pageAttempts = 0;

  @override
  Future<List<PokemonDto>> fetchPage({
    required int limit,
    required int offset,
  }) async {
    pageAttempts++;
    if (failPageTimes > 0) {
      failPageTimes--;
      throw failureToThrow;
    }
    return super.fetchPage(limit: limit, offset: offset);
  }
}

void main() {
  late AppDatabase db;
  late PokemonLocalDataSource local;
  late _FlakyRemoteDataSource remote;
  late List<bool> retryStates;
  late PokemonRepositoryImpl repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    local = PokemonLocalDataSource(db);
    remote = _FlakyRemoteDataSource(total: 20);
    retryStates = [];
    repository = PokemonRepositoryImpl(
      local,
      remote,
      SyncCoordinator(),
      maxRetryAttempts: 3,
      retryDelay: (_) async {},
      onRetryStateChanged: retryStates.add,
    );
  });

  tearDown(() => db.close());

  group('reintentos con backoff (3.A3)', () {
    test(
      'se recupera de fallos transitorios y notifica waitingRetry',
      () async {
        remote.failPageTimes = 2;

        await repository.syncCatalog();

        expect(remote.pageAttempts, 3);
        expect(retryStates, contains(true));
        expect(retryStates.last, isFalse);
        expect(await repository.countLocal(), 20);
      },
    );

    test('no reintenta ante RateLimitFailure (HTTP 429)', () async {
      remote
        ..failPageTimes = 3
        ..failureToThrow = const RateLimitFailure();

      await expectLater(
        repository.syncCatalog(),
        throwsA(isA<RateLimitFailure>()),
      );

      expect(remote.pageAttempts, 1);
      expect(retryStates, isNot(contains(true)));
    });
  });

  group('restauración remoto → local (OF-19 a OF-21, PA-16)', () {
    test(
      'detecta y restaura filas alteradas sin tocar favoritos, trivia ni logros',
      () async {
        await repository.syncCatalog();

        // Datos del usuario que nunca deben borrarse ni alterarse (OF-21).
        final favorites = FavoriteRepositoryImpl(db);
        final trivia = TriviaRepositoryImpl(db);
        await favorites.toggle(1);
        await trivia.saveResult(
          TriviaResult(
            score: 450,
            correctAnswers: 4,
            totalQuestions: 5,
            playedAt: DateTime(2026, 12, 5, 10, 0),
          ),
        );
        await trivia.unlock(AchievementKind.firstGame);

        // Alteración manual en SQLite (simulando inspector de BD en PA-16).
        await (db.update(db.pokemonTable)..where((t) => t.id.equals(1))).write(
          const PokemonTableCompanion(
            name: Value('corrupted-name'),
            baseTotal: Value(9999),
          ),
        );

        final restored = await repository.verifyCatalogIntegrity();
        expect(restored, 1);

        final pokemon = await repository
            .watchPokemon(const PokemonFilter())
            .first;
        final first = pokemon.firstWhere((p) => p.id == 1);
        expect(first.name, 'pokemon-1');
        expect(first.baseTotal, 301);

        // Favoritos, ranking y logros siguen intactos.
        expect(await favorites.watchFavoriteIds().first, {1});
        expect((await trivia.watchRanking().first).single.score, 450);
        expect(
          (await trivia.watchAchievements().first).single.kind,
          AchievementKind.firstGame,
        );

        // Si ya no hay alteraciones, la siguiente verificación restaura 0.
        expect(await repository.verifyCatalogIntegrity(), 0);
      },
    );

    test(
      'verifyPokemonIntegrity no duplica consulta sin detalle previo (PA-02) '
      'y restaura alteraciones en detalle ya guardado (PA-16)',
      () async {
        remote
          ..details[6] = detailFixture('charizard')
          ..typeChart = typeChartFixture();

        // Sin detalle guardado aún: no debe hacer consulta GraphQL extra.
        expect(await repository.verifyPokemonIntegrity(6), isFalse);
        expect(remote.requestedDetails, isEmpty);

        // Primera consulta real de detalle (PA-02).
        final initial = await repository
            .watchDetail(6)
            .firstWhere((d) => d != null);
        expect(initial!.pokemon.name, 'charizard');
        expect(remote.requestedDetails, [6]);

        // Favorito que nunca debe alterarse.
        final favorites = FavoriteRepositoryImpl(db);
        await favorites.toggle(6);

        // Alteración local en SQLite (PA-16).
        await (db.update(db.pokemonTable)..where((t) => t.id.equals(6))).write(
          const PokemonTableCompanion(name: Value('altered-charizard')),
        );

        // Al verificar el detalle ya guardado, detecta y restaura.
        expect(await repository.verifyPokemonIntegrity(6), isTrue);
        expect(remote.requestedDetails, [6, 6]);

        final restored = await local.readDetail(6);
        expect(restored!.pokemon.row.name, 'charizard');
        expect(await favorites.watchFavoriteIds().first, {6});
      },
    );
  });
}

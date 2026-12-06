import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/domain/entities/connectivity_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_local_datasource.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/local/pokemon_upsert.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/repositories/sync_repository_impl.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/sync_status.dart';

import '../../../helpers/fake_api_health_checker.dart';
import '../../../helpers/fake_connectivity_repository.dart';

void main() {
  late AppDatabase db;
  late PokemonLocalDataSource local;
  late FakeConnectivityRepository connectivity;
  late FakeApiHealthChecker healthChecker;
  late StreamController<bool> retryController;
  late SyncRepositoryImpl repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    local = PokemonLocalDataSource(db);
    connectivity = FakeConnectivityRepository();
    healthChecker = FakeApiHealthChecker();
    retryController = StreamController<bool>.broadcast();
    repository = SyncRepositoryImpl(
      local: local,
      connectivity: connectivity,
      healthChecker: healthChecker,
      retryWaitingStream: retryController.stream,
      settleDelay: const Duration(milliseconds: 10),
    );
  });

  tearDown(() async {
    await retryController.close();
    await db.close();
  });

  test(
    'watchSyncInfo refleja metadatos persistidos, conteo local y waitingRetry',
    () async {
      final savedAt = DateTime(2026, 12, 5, 9, 15);
      await local.upsertAll([
        PokemonUpsert(
          pokemon: PokemonTableCompanion.insert(
            id: const Value(1),
            dexNumber: 1,
            name: 'bulbasaur',
            generation: 1,
          ),
          types: const [(id: 12, name: 'grass')],
        ),
      ]);
      await local.saveSyncMetadata(
        resourceKey: 'pokemon_catalog',
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: savedAt,
      );

      final info = await repository.watchSyncInfo().first;
      expect(info.state, SyncState.completed);
      expect(info.lastSuccessAt, savedAt);
      expect(info.localCount, 1);
      expect(info.isPartial, isFalse);

      final futureRetry = repository.watchSyncInfo().firstWhere(
        (item) => item.state == SyncState.waitingRetry,
      );
      retryController.add(true);
      final retryInfo = await futureRetry;
      expect(retryInfo.state, SyncState.waitingRetry);
      expect(retryInfo.lastSuccessAt, savedAt);
    },
  );

  test(
    'watchServiceStatus distingue offline, online y serviceUnavailable',
    () async {
      final emitted = <ServiceStatus>[];
      final sub = repository.watchServiceStatus().listen(emitted.add);

      connectivity.emit(ConnectivityStatus.offline);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(emitted.last, ServiceStatus.offline);

      healthChecker.reachable = false;
      connectivity.emit(ConnectivityStatus.online);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(emitted.last, ServiceStatus.serviceUnavailable);

      healthChecker.reachable = true;
      connectivity.emit(ConnectivityStatus.online);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(emitted.last, ServiceStatus.online);

      await sub.cancel();
    },
  );
}

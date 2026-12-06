import 'dart:async';

import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/sync_status.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/sync_repository.dart';

/// Repositorio falso de estado de sincronización para pruebas de widgets sin BD.
class FakeSyncRepository implements SyncRepository {
  FakeSyncRepository({
    this.initialServiceStatus = ServiceStatus.verifying,
    this.initialSyncInfo,
  });

  final ServiceStatus initialServiceStatus;
  final CatalogSyncInfo? initialSyncInfo;

  final _serviceController = StreamController<ServiceStatus>.broadcast();
  final _syncInfoController = StreamController<CatalogSyncInfo>.broadcast();

  void emitSyncInfo(CatalogSyncInfo info) => _syncInfoController.add(info);

  @override
  Stream<ServiceStatus> watchServiceStatus() async* {
    yield initialServiceStatus;
    yield* _serviceController.stream;
  }

  @override
  Stream<CatalogSyncInfo> watchSyncInfo() async* {
    if (initialSyncInfo != null) yield initialSyncInfo!;
    yield* _syncInfoController.stream;
  }

  Future<void> dispose() async {
    await _serviceController.close();
    await _syncInfoController.close();
  }
}

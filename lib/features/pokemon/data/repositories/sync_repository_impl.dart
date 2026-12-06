import 'dart:async';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/tables/sync_metadata_table.dart';
import '../../../../core/network/api_health_checker.dart';
import '../../../connectivity/domain/entities/connectivity_status.dart';
import '../../../connectivity/domain/repositories/connectivity_repository.dart';
import '../../domain/entities/sync_status.dart';
import '../../domain/repositories/sync_repository.dart';
import '../local/pokemon_local_datasource.dart';

/// Implementación de solo lectura del estado de servicio y sincronización
/// (`3.A1`, `3.A6`, `IND-02`, `IND-04`, `PS-09`).
///
/// Lee el estado persistido en `sync_metadata_table` y el conteo real de
/// `pokemon_table`, de modo que la fecha de última sincronización se conserva
/// incluso tras reiniciar la app sin conexión.
class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl({
    this.local,
    required this.connectivity,
    required this.healthChecker,
    this.retryWaitingStream,
    this.settleDelay = const Duration(seconds: 1),
  });

  static const String _catalogKey = 'pokemon_catalog';

  final PokemonLocalDataSource? local;
  final ConnectivityRepository connectivity;
  final ApiHealthChecker healthChecker;
  final Stream<bool>? retryWaitingStream;
  final Duration settleDelay;

  @override
  Stream<ServiceStatus> watchServiceStatus() {
    return Stream<ServiceStatus>.multi((controller) {
      Timer? timer;
      var cancelled = false;
      controller.add(ServiceStatus.verifying);

      Future<void> evaluate(ConnectivityStatus network) async {
        if (cancelled) return;
        if (network == ConnectivityStatus.offline) {
          controller.add(ServiceStatus.offline);
          return;
        }
        controller.add(ServiceStatus.verifying);
        final reachable = await healthChecker.isApiReachable();
        if (cancelled) return;
        controller.add(
          reachable ? ServiceStatus.online : ServiceStatus.serviceUnavailable,
        );
      }

      final subscription = connectivity.watchStatus().listen(
        (status) {
          timer?.cancel();
          timer = Timer(settleDelay, () => unawaited(evaluate(status)));
        },
        onError: controller.addError,
        onDone: controller.close,
      );

      controller.onCancel = () {
        cancelled = true;
        timer?.cancel();
        return subscription.cancel();
      };
    });
  }

  @override
  Stream<CatalogSyncInfo> watchSyncInfo() {
    final localData = local;
    if (localData == null) return const Stream.empty();

    return Stream<CatalogSyncInfo>.multi((controller) {
      SyncMetadataRow? metadata;
      var localCount = 0;
      var waitingRetry = false;
      var hasMetadata = false;
      var hasCount = false;

      void emit() {
        if (!hasMetadata || !hasCount) return;
        controller.add(
          _buildInfo(
            metadata: metadata,
            localCount: localCount,
            waitingRetry: waitingRetry,
          ),
        );
      }

      final metaSub = localData.watchSyncMetadata(_catalogKey).listen((row) {
        metadata = row;
        hasMetadata = true;
        emit();
      }, onError: controller.addError);

      final countSub = localData.watchCount().listen((count) {
        localCount = count;
        hasCount = true;
        emit();
      }, onError: controller.addError);

      final retrySub = retryWaitingStream?.listen((waiting) {
        if (waitingRetry == waiting) return;
        waitingRetry = waiting;
        emit();
      });

      controller.onCancel = () async {
        await metaSub.cancel();
        await countSub.cancel();
        await retrySub?.cancel();
      };
    });
  }

  CatalogSyncInfo _buildInfo({
    required SyncMetadataRow? metadata,
    required int localCount,
    required bool waitingRetry,
  }) {
    final state = waitingRetry
        ? SyncState.waitingRetry
        : switch (metadata?.status) {
            SyncStatus.syncing => SyncState.syncing,
            SyncStatus.completed => SyncState.completed,
            SyncStatus.failed => SyncState.failed,
            null => SyncState.idle,
          };

    final isPartial =
        state != SyncState.completed &&
        (localCount > 0 || metadata?.lastSuccessAt == null);

    return CatalogSyncInfo(
      state: state,
      lastSuccessAt: metadata?.lastSuccessAt,
      isPartial: isPartial,
      localCount: localCount,
    );
  }
}

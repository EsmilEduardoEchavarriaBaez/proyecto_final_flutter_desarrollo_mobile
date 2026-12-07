import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sync_status.dart';
import '../../pokemon_dependencies.dart';
import 'pokemon_catalog_providers.dart';

/// Stream persistido de [CatalogSyncInfo] leído desde `SyncRepository`
/// (`sync_metadata_table` + conteo real de `pokemon_table`).
final persistedSyncInfoProvider = StreamProvider<CatalogSyncInfo>((ref) {
  return ref.watch(syncRepositoryProvider).watchSyncInfo();
}, retry: (retryCount, error) => null);

/// Estado enriquecido de sincronización para el indicador global (`IND-04`).
///
/// Combina la información persistida en `SyncRepository` (fecha de última sync
/// que sobrevive reinicios offline y estado `waitingRetry`) con el controlador
/// activo de sincronización ([catalogSyncProvider]).
class CatalogSyncInfoNotifier extends Notifier<CatalogSyncInfo> {
  DateTime? _lastSuccessAt;

  @override
  CatalogSyncInfo build() {
    final persisted = ref.watch(persistedSyncInfoProvider).value;
    final sync = ref.watch(catalogSyncProvider);
    final localCount =
        persisted?.localCount ??
        ref.watch(localPokemonCountProvider).value ??
        0;

    final lastSuccessAt = persisted?.lastSuccessAt ?? _lastSuccessAt;
    if (lastSuccessAt != null) _lastSuccessAt = lastSuccessAt;

    if (persisted?.state == SyncState.waitingRetry) {
      return CatalogSyncInfo(
        state: SyncState.waitingRetry,
        lastSuccessAt: lastSuccessAt,
        isPartial: true,
        localCount: localCount,
      );
    }

    if (sync.isLoading || persisted?.state == SyncState.syncing) {
      return CatalogSyncInfo(
        state: SyncState.syncing,
        lastSuccessAt: lastSuccessAt,
        isPartial: true,
        localCount: localCount,
      );
    }

    if (sync.hasError || persisted?.state == SyncState.failed) {
      return CatalogSyncInfo(
        state: SyncState.failed,
        lastSuccessAt: lastSuccessAt,
        isPartial: persisted?.isPartial ?? true,
        localCount: localCount,
      );
    }

    final resolvedSuccessAt = persisted != null
        ? lastSuccessAt
        : (lastSuccessAt ?? DateTime.now());
    if (resolvedSuccessAt != null) _lastSuccessAt = resolvedSuccessAt;
    return CatalogSyncInfo(
      state: persisted?.state ?? SyncState.completed,
      lastSuccessAt: resolvedSuccessAt,
      isPartial: persisted?.isPartial ?? false,
      localCount: localCount,
    );
  }
}

final catalogSyncInfoProvider =
    NotifierProvider<CatalogSyncInfoNotifier, CatalogSyncInfo>(
      CatalogSyncInfoNotifier.new,
    );

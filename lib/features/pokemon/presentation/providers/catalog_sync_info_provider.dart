import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sync_status.dart';
import 'pokemon_catalog_providers.dart';

/// Estado enriquecido de sincronización para el indicador global (`IND-04`).
///
/// Mientras `SyncRepositoryImpl` se conecta desde la capa `data` (Opción A),
/// este provider deriva [CatalogSyncInfo] del estado de [catalogSyncProvider]
/// y conserva la hora de la última sincronización exitosa.
class CatalogSyncInfoNotifier extends Notifier<CatalogSyncInfo> {
  DateTime? _lastSuccessAt;

  @override
  CatalogSyncInfo build() {
    final sync = ref.watch(catalogSyncProvider);
    final localCount = ref.watch(localPokemonCountProvider).value ?? 0;

    if (sync.isLoading) {
      return CatalogSyncInfo(
        state: SyncState.syncing,
        lastSuccessAt: _lastSuccessAt,
        isPartial: true,
        localCount: localCount,
      );
    }

    if (sync.hasError) {
      return CatalogSyncInfo(
        state: SyncState.failed,
        lastSuccessAt: _lastSuccessAt,
        isPartial: true,
        localCount: localCount,
      );
    }

    _lastSuccessAt ??= DateTime.now();
    return CatalogSyncInfo(
      state: SyncState.completed,
      lastSuccessAt: _lastSuccessAt,
      isPartial: false,
      localCount: localCount,
    );
  }
}

final catalogSyncInfoProvider =
    NotifierProvider<CatalogSyncInfoNotifier, CatalogSyncInfo>(
      CatalogSyncInfoNotifier.new,
    );

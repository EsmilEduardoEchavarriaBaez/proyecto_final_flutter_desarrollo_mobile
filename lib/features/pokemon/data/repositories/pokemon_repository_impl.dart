import '../../../../core/database/app_database.dart';
import '../../../../core/database/tables/sync_metadata_table.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../local/pokemon_local_datasource.dart';
import '../mappers/pokemon_mapper.dart';
import '../remote/pokemon_remote_datasource.dart';
import '../sync/sync_coordinator.dart';

/// Implementación offline-first del catálogo de Pokémon.
///
/// - Leer: siempre de la base local ([watchPokemon]).
/// - Sincronizar: descarga PokeAPI página a página y guarda cada página en la
///   base local ([syncCatalog]). La interfaz se entera de los datos nuevos
///   porque observa esa base, no porque reciba la respuesta de la red.
class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(this._local, this._remote, this._syncCoordinator);

  final PokemonLocalDataSource _local;
  final PokemonRemoteDataSource _remote;
  final SyncCoordinator _syncCoordinator;

  /// Nombre con el que se guardan los metadatos de sincronización del catálogo.
  static const String _resourceKey = 'pokemon_catalog';

  /// Cantidad de Pokémon que se piden en cada página.
  static const int _pageSize = 50;

  /// Tiempo durante el cual una sincronización completa se considera vigente.
  static const Duration _maxAge = Duration(hours: 24);

  @override
  Stream<List<Pokemon>> watchPokemon(PokemonFilter filter) {
    // TODO 2.A1: aplicar `filter` (búsqueda, tipos, generación, orden) en el
    // datasource. Por ahora devuelve el catálogo completo.
    final query = filter.nameQuery.trim().toLowerCase();
    return _local.watchAll().map(
      (items) => [
        for (final item in items)
          if (query.isEmpty || item.row.name.toLowerCase().contains(query))
            PokemonMapper.toEntity(item.row, item.types),
      ],
    );
  }

  @override
  Stream<PokemonDetail?> watchDetail(int id) {
    // TODO 2.A3: leer el detalle local y pedirlo a GraphQL si no existe.
    return Stream<PokemonDetail?>.value(null);
  }

  @override
  Future<void> syncCatalog({bool force = false}) {
    return _syncCoordinator.run(() => _downloadCatalog(force: force));
  }

  @override
  Future<int> verifyCatalogIntegrity() async {
    // TODO 4.A2: comparar la base local con PokeAPI y restaurar filas alteradas.
    return 0;
  }

  @override
  Future<int> countLocal() => _local.count();

  Future<void> _downloadCatalog({required bool force}) async {
    final metadata = await _local.getSyncMetadata(_resourceKey);
    if (!force && _isUpToDate(metadata)) return;

    // Una sincronización que no terminó se reanuda donde se quedó; una que
    // terminó se repite desde el principio.
    final lastSyncCompleted = metadata?.status == SyncStatus.completed;
    var offset = lastSyncCompleted ? 0 : metadata?.nextOffset ?? 0;

    try {
      while (true) {
        await _local.saveSyncMetadata(
          resourceKey: _resourceKey,
          status: SyncStatus.syncing,
          nextOffset: offset,
        );

        final page = await _remote.fetchPage(limit: _pageSize, offset: offset);
        await _local.upsertAll(page.map(PokemonMapper.toUpsert).toList());
        offset += page.length;

        // Una página incompleta significa que ya no quedan más Pokémon.
        if (page.length < _pageSize) break;
      }

      await _local.saveSyncMetadata(
        resourceKey: _resourceKey,
        status: SyncStatus.completed,
        nextOffset: 0,
        lastSuccessAt: DateTime.now(),
      );
    } on Failure {
      // Se anota dónde se quedó para reanudar en el próximo intento. Lo ya
      // guardado en la base local no se toca.
      await _local.saveSyncMetadata(
        resourceKey: _resourceKey,
        status: SyncStatus.failed,
        nextOffset: offset,
      );
      rethrow;
    }
  }

  /// Indica si la última sincronización terminó bien y todavía está vigente.
  bool _isUpToDate(SyncMetadataRow? metadata) {
    final lastSuccessAt = metadata?.lastSuccessAt;
    if (metadata?.status != SyncStatus.completed || lastSuccessAt == null) {
      return false;
    }
    return DateTime.now().difference(lastSuccessAt) < _maxAge;
  }
}

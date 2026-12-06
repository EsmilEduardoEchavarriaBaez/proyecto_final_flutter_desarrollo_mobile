import 'dart:async';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/tables/sync_metadata_table.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../local/pokemon_local_datasource.dart';
import '../mappers/pokemon_detail_mapper.dart';
import '../mappers/pokemon_mapper.dart';
import '../remote/pokemon_remote_datasource.dart';
import '../sync/sync_coordinator.dart';

/// Implementación offline-first del catálogo y del detalle de Pokémon.
///
/// - Leer: siempre de la base local ([watchPokemon], [watchDetail]).
/// - Sincronizar: descarga PokeAPI y guarda en la base local. La interfaz se
///   entera de los datos nuevos porque observa esa base, no porque reciba la
///   respuesta de la red.
class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(this._local, this._remote, this._syncCoordinator);

  final PokemonLocalDataSource _local;
  final PokemonRemoteDataSource _remote;
  final SyncCoordinator _syncCoordinator;

  /// Nombre con el que se guardan los metadatos de sincronización del catálogo.
  static const String _resourceKey = 'pokemon_catalog';

  /// Cantidad de Pokémon que se piden en cada página.
  static const int _pageSize = 50;

  /// Tiempo durante el cual una descarga completa (del catálogo o de un
  /// detalle) se considera vigente.
  static const Duration _maxAge = Duration(hours: 24);

  /// Descargas de detalle en curso, por id: nunca se piden dos veces a la vez
  /// los datos del mismo Pokémon (RNF-RES-03).
  final Map<int, Future<void>> _detailDownloads = {};

  /// Descarga de la tabla de tipos en curso, si hay una.
  Future<void>? _typeChartDownload;

  @override
  Stream<List<Pokemon>> watchPokemon(PokemonFilter filter) {
    // El filtro y el orden los resuelve la base de datos (RF-FIL-01, 03).
    return _local
        .watchAll(filter: filter)
        .map(
          (items) => [
            for (final item in items)
              PokemonMapper.toEntity(item.row, item.types),
          ],
        );
  }

  /// Detalle del Pokémon leído de la base local (OF-16).
  ///
  /// Al suscribirse, si el detalle no está guardado o ya no está vigente, se
  /// pide a PokeAPI en segundo plano (Online-Preferred). Lo descargado se
  /// guarda en la base y llega a la pantalla por este mismo stream.
  ///
  /// Si la descarga falla y no hay nada guardado, el stream emite el
  /// [Failure] como error. Si ya había un detalle guardado, se sigue
  /// mostrando y el fallo no lo borra (OF-04).
  @override
  Stream<PokemonDetail?> watchDetail(int id) {
    return Stream<PokemonDetail?>.multi((controller) {
      var cancelled = false;
      final subscription = _local
          .watchDetail(id)
          .listen(
            (record) => controller.add(
              record == null ? null : PokemonDetailMapper.toEntity(record),
            ),
            onError: controller.addError,
          );

      unawaited(
        _refreshDetail(id).then<void>(
          (_) {},
          onError: (Object error) {
            if (!cancelled) controller.addError(error);
          },
        ),
      );

      controller.onCancel = () {
        cancelled = true;
        return subscription.cancel();
      };
    });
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

  // ---------------------------------------------------------------------------
  // Catálogo
  // ---------------------------------------------------------------------------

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

  /// Indica si la descarga terminó bien y todavía está vigente.
  bool _isUpToDate(SyncMetadataRow? metadata) {
    final lastSuccessAt = metadata?.lastSuccessAt;
    if (metadata?.status != SyncStatus.completed || lastSuccessAt == null) {
      return false;
    }
    return DateTime.now().difference(lastSuccessAt) < _maxAge;
  }

  // ---------------------------------------------------------------------------
  // Detalle
  // ---------------------------------------------------------------------------

  /// Pide el detalle a PokeAPI si no está guardado o ya no está vigente.
  ///
  /// Lanza el [Failure] solo cuando no hay ningún detalle guardado; si lo
  /// hay, se conserva y la pantalla lo sigue mostrando (P-05).
  Future<void> _refreshDetail(int id) async {
    final metadata = await _local.getSyncMetadata(
      PokemonLocalDataSource.detailResourceKey(id),
    );
    if (_isUpToDate(metadata)) return;

    try {
      await _downloadDetailOnce(id);
    } on Failure {
      if (metadata?.lastSuccessAt == null) rethrow;
    }
  }

  /// Si ya hay una descarga del mismo Pokémon en curso, espera esa.
  Future<void> _downloadDetailOnce(int id) {
    final running = _detailDownloads[id];
    if (running != null) return running;

    // El cuerpo con llaves importa: `remove` devuelve el Future quitado, y si
    // el callback lo devolviera, `whenComplete` se quedaría esperándose a sí
    // mismo.
    final download = _downloadDetail(id).whenComplete(() {
      _detailDownloads.remove(id);
    });
    _detailDownloads[id] = download;
    return download;
  }

  Future<void> _downloadDetail(int id) async {
    try {
      // Los matchups del detalle se calculan con la tabla de tipos.
      await _ensureTypeChart();

      final dto = await _remote.fetchDetail(id);
      // PokeAPI respondió, pero sin ese Pokémon.
      if (dto == null) throw const GraphQLFailure();

      await _local.saveDetail(PokemonDetailMapper.toUpsert(dto));
    } on Failure {
      // El fallo queda registrado; el detalle guardado antes no se toca.
      await _local.saveSyncMetadata(
        resourceKey: PokemonLocalDataSource.detailResourceKey(id),
        status: SyncStatus.failed,
        nextOffset: 0,
      );
      rethrow;
    }
  }

  /// Descarga la tabla de efectividad entre tipos la primera vez que hace
  /// falta (RF-DET-06). No cambia, así que no se vuelve a pedir.
  Future<void> _ensureTypeChart() {
    return _typeChartDownload ??= _downloadTypeChartIfMissing().whenComplete(
      () {
        _typeChartDownload = null;
      },
    );
  }

  Future<void> _downloadTypeChartIfMissing() async {
    final metadata = await _local.getSyncMetadata(
      PokemonLocalDataSource.typeChartResourceKey,
    );
    if (metadata?.status == SyncStatus.completed) return;

    final chart = await _remote.fetchTypeChart();
    final rows = PokemonDetailMapper.typeChartToRows(chart);
    await _local.saveTypeChart(types: rows.types, matchups: rows.matchups);
  }
}

import 'dart:async';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/logging/network_log.dart';
import '../../../../core/retry/retry_with_backoff.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_filter.dart';
import '../../domain/entities/sync_status.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../local/pokemon_local_datasource.dart';
import '../local/pokemon_upsert.dart';
import '../mappers/pokemon_detail_mapper.dart';
import '../mappers/pokemon_mapper.dart';
import '../remote/dto/pokemon_dto.dart';
import '../remote/pokemon_remote_datasource.dart';
import '../sync/sync_coordinator.dart';

/// Implementación offline-first del catálogo y del detalle de Pokémon.
///
/// - Leer: siempre de la base local ([watchPokemon], [watchDetail]).
/// - Sincronizar: descarga PokeAPI y guarda en la base local. La interfaz se
///   entera de los datos nuevos porque observa esa base, no porque reciba la
///   respuesta de la red.
class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(
    this._local,
    this._remote,
    this._syncCoordinator, {
    this.maxRetryAttempts = 3,
    this.retryBaseDelay = const Duration(seconds: 1),
    this.retryDelay = Future.delayed,
    this.onRetryStateChanged,
    this.onImagesDiscovered,
  });

  final PokemonLocalDataSource _local;
  final PokemonRemoteDataSource _remote;
  final SyncCoordinator _syncCoordinator;
  final int maxRetryAttempts;
  final Duration retryBaseDelay;
  final DelayFunction retryDelay;
  final void Function(bool waiting)? onRetryStateChanged;

  /// Callback opcional para precargar imágenes en caché de disco en segundo
  /// plano conforme llegan las páginas del catálogo (PA-03, PA-10).
  final Future<void> Function(Iterable<String> urls)? onImagesDiscovered;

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

  /// Verificaciones de integridad de detalle en curso, por id, para evitar
  /// peticiones duplicadas si dos llamadas coinciden.
  final Map<int, Future<bool>> _integrityChecks = {};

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
  /// pide a PokeAPI en segundo plano (Offline-First / stale-while-revalidate).
  /// Lo descargado se guarda en la base y llega a la pantalla por este mismo
  /// stream.
  ///
  /// Si la descarga falla y no hay nada guardado, el stream emite el
  /// [Failure] como error. Si ya había un detalle guardado, se sigue
  /// mostrando y el fallo no lo borra (OF-04).
  @override
  Stream<PokemonDetail?> watchDetail(int id) {
    return Stream<PokemonDetail?>.multi((controller) {
      var cancelled = false;
      var refreshDone = false;
      var refreshFailed = false;

      final subscription = _local.watchDetail(id).listen((record) {
        if (record != null) {
          refreshFailed = false;
          controller.add(PokemonDetailMapper.toEntity(record));
          return;
        }
        // Mientras la descarga inicial está en curso (o acaba de fallar al
        // registrar `status = failed` en `sync_metadata_table`), no emitimos
        // `null` para no tapar el indicador de carga ni sobrescribir el error
        // con «Detalle no disponible».
        if (refreshDone && !refreshFailed) {
          controller.add(null);
        }
      }, onError: controller.addError);

      unawaited(
        _refreshDetail(id).then<void>(
          (_) {
            refreshDone = true;
          },
          onError: (Object error) {
            refreshDone = true;
            refreshFailed = true;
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

  /// Compara las filas locales de `pokemon_table` (y sus tipos) contra PokeAPI
  /// y restaura cualquier fila alterada (OF-19 a OF-21, PS-12).
  ///
  /// El remoto siempre prevalece sobre los datos de PokeAPI; las tablas del
  /// usuario (`favorite_table`, `trivia_result_table`, `trivia_answer_table`,
  /// `achievement_table`) nunca se modifican ni se eliminan.
  ///
  /// Devuelve cuántas filas locales fueron restauradas.
  @override
  Future<int> verifyCatalogIntegrity() async {
    final localItems = await _local.readAllWithTypes();
    if (localItems.isEmpty) return 0;

    final localById = {for (final item in localItems) item.row.id: item};
    var restored = 0;
    var offset = 0;

    while (true) {
      final page = await _withRetry(
        () => _remote.fetchPage(limit: _pageSize, offset: offset),
      );
      if (page.isEmpty) break;

      final altered = <PokemonUpsert>[];
      for (final dto in page) {
        final localItem = localById[dto.id];
        if (localItem != null && _differsFromRemote(localItem, dto)) {
          altered.add(PokemonMapper.toUpsert(dto));
        }
      }

      if (altered.isNotEmpty) {
        await _local.upsertAll(altered);
        restored += altered.length;
      }

      offset += page.length;
      if (page.length < _pageSize) break;
    }

    return restored;
  }

  /// Verifica un Pokémon puntual contra PokeAPI al abrir su detalle (PA-16).
  ///
  /// Solo revalida si el detalle ya estaba guardado y no hay una descarga en
  /// curso (evita duplicar la consulta inicial de `watchDetail` en PA-02).
  /// Si algún dato local del catálogo fue alterado, restaura la versión
  /// oficial de PokeAPI sin tocar favoritos ni trivia.
  /// Devuelve `true` si se detectó y restauró una diferencia.
  @override
  Future<bool> verifyPokemonIntegrity(int id) {
    if (_detailDownloads.containsKey(id)) return Future.value(false);
    final running = _integrityChecks[id];
    if (running != null) return running;

    final check = _runPokemonIntegrityCheck(id).whenComplete(() {
      _integrityChecks.remove(id);
    });
    _integrityChecks[id] = check;
    return check;
  }

  Future<bool> _runPokemonIntegrityCheck(int id) async {
    // Si el detalle aún no está en local, `watchDetail` se encarga de la
    // descarga inicial y ya guarda los datos oficiales de PokeAPI (PA-02).
    final localDetail = await _local.readDetail(id);
    if (localDetail == null || _detailDownloads.containsKey(id)) return false;

    final dto = await _withRetry(() => _remote.fetchDetail(id));
    if (dto == null) return false;

    if (!_differsFromRemote(localDetail.pokemon, dto.pokemon)) return false;

    await _ensureTypeChart();
    await _local.saveDetail(PokemonDetailMapper.toUpsert(dto));
    return true;
  }

  /// Compara todos los campos derivados de PokeAPI contra la fila local.
  bool _differsFromRemote(PokemonWithTypes local, PokemonDto remote) {
    final row = local.row;
    if (row.dexNumber != remote.dexNumber ||
        row.name != remote.name ||
        row.generation != PokemonMapper.generationOf(remote.dexNumber) ||
        row.baseTotal != remote.baseTotal ||
        row.heightDm != remote.heightDm ||
        row.weightHg != remote.weightHg ||
        row.imageUrl != remote.imageUrl) {
      return true;
    }

    final remoteTypes = [for (final t in remote.types) t.name];
    if (local.types.length != remoteTypes.length) return true;
    for (var i = 0; i < remoteTypes.length; i++) {
      if (local.types[i] != remoteTypes[i]) return true;
    }
    return false;
  }

  /// Ejecuta [task] con backoff exponencial para errores transitorios (3.A3).
  Future<T> _withRetry<T>(Future<T> Function() task) async {
    try {
      return await retryWithBackoff(
        task,
        maxAttempts: maxRetryAttempts,
        baseDelay: retryBaseDelay,
        delay: retryDelay,
        onRetry: (attempt, wait, error) {
          logNetwork(
            'reintento #$attempt en ${wait.inMilliseconds} ms tras $error',
          );
          onRetryStateChanged?.call(true);
        },
      );
    } finally {
      onRetryStateChanged?.call(false);
    }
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
    final lastSyncCompleted = metadata?.status == SyncState.completed;
    var offset = lastSyncCompleted ? 0 : metadata?.nextOffset ?? 0;

    try {
      while (true) {
        await _local.saveSyncMetadata(
          resourceKey: _resourceKey,
          status: SyncState.syncing,
          nextOffset: offset,
        );

        final page = await _withRetry(
          () => _remote.fetchPage(limit: _pageSize, offset: offset),
        );
        await _local.upsertAll(page.map(PokemonMapper.toUpsert).toList());
        final prefetch = onImagesDiscovered;
        if (prefetch != null) {
          final urls = [
            for (final dto in page)
              if (dto.imageUrl != null && dto.imageUrl!.isNotEmpty)
                dto.imageUrl!,
          ];
          if (urls.isNotEmpty) unawaited(prefetch(urls));
        }
        offset += page.length;

        // Una página incompleta significa que ya no quedan más Pokémon.
        if (page.length < _pageSize) break;
      }

      await _local.saveSyncMetadata(
        resourceKey: _resourceKey,
        status: SyncState.completed,
        nextOffset: 0,
        lastSuccessAt: DateTime.now(),
      );
    } on Failure {
      // Se anota dónde se quedó para reanudar en el próximo intento. Lo ya
      // guardado en la base local no se toca.
      await _local.saveSyncMetadata(
        resourceKey: _resourceKey,
        status: SyncState.failed,
        nextOffset: offset,
      );
      rethrow;
    }
  }

  /// Indica si la descarga terminó bien y todavía está vigente.
  bool _isUpToDate(SyncMetadataRow? metadata) {
    final lastSuccessAt = metadata?.lastSuccessAt;
    if (metadata?.status != SyncState.completed || lastSuccessAt == null) {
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

      final dto = await _withRetry(() => _remote.fetchDetail(id));
      // PokeAPI respondió, pero sin ese Pokémon.
      if (dto == null) throw const GraphQLFailure();

      await _local.saveDetail(PokemonDetailMapper.toUpsert(dto));
    } on Failure {
      // El fallo queda registrado; el detalle guardado antes no se toca.
      await _local.saveSyncMetadata(
        resourceKey: PokemonLocalDataSource.detailResourceKey(id),
        status: SyncState.failed,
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
    if (metadata?.status == SyncState.completed) return;

    final chart = await _withRetry(_remote.fetchTypeChart);
    final rows = PokemonDetailMapper.typeChartToRows(chart);
    await _local.saveTypeChart(types: rows.types, matchups: rows.matchups);
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cache/pokemon_image_cache.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/api_health_provider.dart';
import '../../core/network/api_outage_simulator.dart';
import '../../core/network/graphql_client.dart';
import '../connectivity/connectivity_dependencies.dart';
import 'data/local/pokemon_local_datasource.dart';
import 'data/local/shared_prefs_filter_preferences.dart';
import 'data/remote/pokemon_remote_datasource.dart';
import 'data/repositories/favorite_repository_impl.dart';
import 'data/repositories/pokemon_repository_impl.dart';
import 'data/repositories/sync_repository_impl.dart';
import 'data/repositories/trivia_repository_impl.dart';
import 'data/sync/sync_coordinator.dart';
import 'domain/repositories/favorite_repository.dart';
import 'domain/repositories/filter_preferences.dart';
import 'domain/repositories/pokemon_repository.dart';
import 'domain/repositories/sync_repository.dart';
import 'domain/repositories/trivia_repository.dart';

final _retryWaitingControllerProvider = Provider<StreamController<bool>>((ref) {
  final controller = StreamController<bool>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

/// Inyección de dependencias de la funcionalidad Pokémon.
///
/// Es el único lugar que conoce las clases concretas de la capa `data`. El
/// provider entrega el repositorio por su contrato ([PokemonRepository]), así
/// la capa `presentation` no sabe si los datos vienen de Drift o de GraphQL,
/// y en las pruebas se puede reemplazar por uno falso.
final pokemonRepositoryProvider = Provider<PokemonRepository>((ref) {
  final retryController = ref.watch(_retryWaitingControllerProvider);
  final imageCache = ref.watch(imageCacheServiceProvider);
  return PokemonRepositoryImpl(
    PokemonLocalDataSource(ref.watch(appDatabaseProvider)),
    PokemonRemoteDataSource(
      ref.watch(graphQLClientProvider),
      isOutageSimulated: () => ref.read(apiOutageSimulatorProvider),
    ),
    SyncCoordinator(),
    onRetryStateChanged: (waiting) {
      if (!retryController.isClosed) retryController.add(waiting);
    },
    onImagesDiscovered: imageCache.prefetchUrls,
  );
});

/// Estado de servicio y sincronización persistido en Drift (`3.A6`, `IND-04`).
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  final retryController = ref.watch(_retryWaitingControllerProvider);
  return SyncRepositoryImpl(
    local: PokemonLocalDataSource(ref.watch(appDatabaseProvider)),
    connectivity: ref.watch(connectivityRepositoryProvider),
    healthChecker: ref.watch(apiHealthCheckerProvider),
    retryWaitingStream: retryController.stream,
  );
});

final favoriteRepositoryProvider = Provider<FavoriteRepository>((ref) {
  return FavoriteRepositoryImpl(ref.watch(appDatabaseProvider));
});

/// Repositorio de trivia (resultados y logros) persistido en Drift (PS-11).
final triviaRepositoryProvider = Provider<TriviaRepository>((ref) {
  return TriviaRepositoryImpl(ref.watch(appDatabaseProvider));
});

/// Preferencias de filtro guardadas entre sesiones (RF-FIL-04).
final filterPreferencesProvider = Provider<FilterPreferences>((ref) {
  return SharedPrefsFilterPreferences();
});

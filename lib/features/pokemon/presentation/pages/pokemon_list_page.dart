import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../connectivity/presentation/widgets/connectivity_indicator.dart';
import '../../../settings/presentation/widgets/settings_action_button.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/filter/pokemon_filter_rules.dart';
import '../providers/catalog_sync_info_provider.dart';
import '../providers/pokemon_catalog_providers.dart';
import '../providers/service_status_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/pokemon_card.dart';
import '../widgets/pokemon_search_bar.dart';

/// Pantalla principal: el catálogo de Pokémon.
///
/// Observa dos cosas distintas:
///
/// - [pokemonListProvider]: los Pokémon guardados en la base local que
///   coinciden con la búsqueda. Es lo único que se pinta en la lista.
/// - [catalogSyncProvider]: cómo va la sincronización con PokeAPI. Solo sirve
///   para mostrar el progreso, el error y el botón «Reintentar».
class PokemonListPage extends ConsumerWidget {
  const PokemonListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(pokemonListProvider);
    final localCount = ref.watch(localPokemonCountProvider).value ?? 0;
    final sync = ref.watch(catalogSyncProvider);
    final syncInfo = ref.watch(catalogSyncInfoProvider);
    final filter = ref.watch(pokemonFilterProvider);
    final query = filter.nameQuery;
    final activeFilters = activeFilterCount(filter);

    final isSyncing = sync.isLoading;
    // Mientras se vuelve a intentar, el error anterior deja de mostrarse.
    final syncError = isSyncing ? null : sync.error;
    final isPartial = syncInfo.isPartial && localCount > 0;

    Future<void> retry() async {
      unawaited(ref.read(serviceStatusProvider.notifier).recheck());
      await ref.read(catalogSyncProvider.notifier).refresh();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokédex'),
        actions: const [ConnectivityIndicator(), SettingsActionButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: isSyncing
              ? const LinearProgressIndicator()
              : const SizedBox(height: 4),
        ),
      ),
      body: Column(
        children: [
          const LocalDataStatusBanner(),
          const PokemonSearchBar(),
          if (isPartial) _PartialCatalogNotice(count: localCount),
          Expanded(
            child: _CatalogBody(
              catalog: catalog,
              query: query,
              hasActiveFilters: activeFilters > 0,
              isSyncing: isSyncing,
              syncError: syncError,
              onRetry: retry,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuerpo de la pantalla: decide qué mostrar según lo que haya guardado,
/// la búsqueda actual y cómo vaya la sincronización.
class _CatalogBody extends StatelessWidget {
  const _CatalogBody({
    required this.catalog,
    required this.query,
    required this.hasActiveFilters,
    required this.isSyncing,
    required this.syncError,
    required this.onRetry,
  });

  /// Pokémon guardados en la base local que coinciden con la búsqueda.
  final AsyncValue<List<Pokemon>> catalog;

  /// Texto de búsqueda actual; vacío si no hay búsqueda.
  final String query;

  /// Hay filtros de tipo, generación u orden activos.
  final bool hasActiveFilters;

  /// Hay una sincronización en curso.
  final bool isSyncing;

  /// Error de la última sincronización; `null` si no falló.
  final Object? syncError;

  /// Vuelve a sincronizar («Reintentar» o deslizar la lista).
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final pokemon = catalog.value;
    // Copia local: Dart solo recuerda que un valor ya no es null en las
    // variables locales, no en los campos de la clase.
    final syncError = this.syncError;

    // 1. La base local todavía no respondió (solo ocurre al abrir la app).
    //    Si además algo falló, se avisa en lugar de dejar la carga para
    //    siempre.
    if (pokemon == null) {
      if (catalog.hasError || syncError != null) {
        return const CatalogMessage(
          icon: Icons.error_outline,
          title: 'No se pudieron leer los datos guardados',
          message: 'Cierra la aplicación y vuelve a abrirla.',
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    // Búsqueda o filtros sin coincidencias: se distingue de «catálogo vacío».
    if (pokemon.isEmpty && (query.isNotEmpty || hasActiveFilters)) {
      final message = switch ((query.isNotEmpty, hasActiveFilters)) {
        (true, true) =>
          'Ningún Pokémon coincide con «$query» y los filtros activos.',
        (true, false) => 'Ningún Pokémon coincide con «$query».',
        (false, true) => 'Ningún Pokémon coincide con los filtros activos.',
        (false, false) => '',
      };
      return CatalogMessage(
        icon: Icons.search_off,
        title: 'Sin resultados',
        message: message,
      );
    }

    // 2. Hay Pokémon guardados: se muestran siempre, aunque la
    //    sincronización siga en curso o haya fallado.
    if (pokemon.isNotEmpty) {
      return Column(
        children: [
          if (syncError != null)
            _SyncErrorBanner(
              message: _errorMessage(syncError),
              onRetry: onRetry,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: onRetry,
              child: GridView.builder(
                padding: const EdgeInsets.all(8),
                physics: const AlwaysScrollableScrollPhysics(),
                // Las columnas se calculan según el ancho de la pantalla.
                // La altura crece con el tamaño de texto del sistema para que
                // nada se corte con el texto al 200 % (RNF-ACC-04).
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 180,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent:
                      210 *
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(1).clamp(1.0, 2.0).toDouble(),
                ),
                itemCount: pokemon.length,
                itemBuilder: (context, index) {
                  final item = pokemon[index];
                  return PokemonCard(key: ValueKey(item.id), pokemon: item);
                },
              ),
            ),
          ),
        ],
      );
    }

    // 3. La base está vacía: qué se muestra depende de la sincronización.
    if (isSyncing) {
      return const _LoadingCatalog();
    }
    if (syncError != null) {
      return CatalogMessage(
        icon: Icons.cloud_off,
        title: 'No se pudo cargar el catálogo',
        message: _errorMessage(syncError),
        onRetry: onRetry,
      );
    }
    return CatalogMessage(
      icon: Icons.catching_pokemon,
      title: 'Aún no hay Pokémon',
      message: 'El catálogo está vacío. Pulsa «Reintentar» para descargarlo.',
      onRetry: onRetry,
    );
  }
}

/// Texto que se le muestra al usuario para un error de sincronización.
String _errorMessage(Object error) {
  return error is Failure ? error.message : 'Ocurrió un error inesperado.';
}

/// Estado de carga: todavía no hay nada guardado y se está descargando.
class _LoadingCatalog extends StatelessWidget {
  const _LoadingCatalog();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Descargando el catálogo…'),
        ],
      ),
    );
  }
}

/// Aviso discreto cuando el catálogo aún no terminó de descargarse (RF-FIL-05).
class _PartialCatalogNotice extends StatelessWidget {
  const _PartialCatalogNotice({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        'Mostrando $count Pokémon descargados',
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}

/// Aviso sobre la lista cuando la sincronización falla pero ya hay datos
/// guardados: la lista se sigue viendo y se ofrece reintentar.
class _SyncErrorBanner extends StatelessWidget {
  const _SyncErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      leading: const Icon(Icons.cloud_off),
      content: Text('No se pudo actualizar el catálogo. $message'),
      actions: [
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../connectivity/presentation/widgets/connectivity_indicator.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/sync_status.dart';
import '../../pokemon_dependencies.dart';
import '../providers/favorites_provider.dart';
import '../providers/pokemon_detail_provider.dart';
import '../providers/service_status_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/detail/abilities_section.dart';
import '../widgets/detail/evolutions_section.dart';
import '../widgets/detail/metadata_section.dart';
import '../widgets/detail/moves_section.dart';
import '../widgets/detail/share_card_sheet.dart';
import '../widgets/detail/stats_section.dart';
import '../widgets/detail/type_matchups_section.dart';
import '../widgets/favorite_button.dart';
import '../widgets/pokemon_formatters.dart';
import '../widgets/pokemon_image.dart';
import '../widgets/pokemon_type_chip.dart';

/// Pantalla de detalle. Muestra la cabecera al instante con los datos de la
/// lista y espera la información completa de la base local.
class PokemonDetailPage extends ConsumerStatefulWidget {
  const PokemonDetailPage({super.key, required this.pokemon});

  final Pokemon pokemon;

  @override
  ConsumerState<PokemonDetailPage> createState() => _PokemonDetailPageState();
}

class _PokemonDetailPageState extends ConsumerState<PokemonDetailPage> {
  String? _selectedFormName;
  bool _showShiny = false;
  bool _integrityChecked = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_verifyIntegrityIfOnline);
  }

  Future<void> _verifyIntegrityIfOnline() async {
    if (!mounted || _integrityChecked) return;
    if (ref.read(serviceStatusProvider) != ServiceStatus.online) return;
    _integrityChecked = true;
    try {
      await ref
          .read(pokemonRepositoryProvider)
          .verifyPokemonIntegrity(widget.pokemon.id);
    } catch (_) {
      // Si falla la comprobación en segundo plano, se conservan los datos locales.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Si la red vuelve a `online` mientras estamos en el detalle:
    // - si aún no hay detalle descargado, reintenta descargarlo;
    // - si ya había detalle, ejecuta la comprobación de integridad (PA-16).
    ref.listen<ServiceStatus>(serviceStatusProvider, (previous, next) {
      if (next != ServiceStatus.online) return;
      final current = ref.read(pokemonDetailProvider(widget.pokemon.id));
      if (current.hasError || current.value == null) {
        ref.invalidate(pokemonDetailProvider(widget.pokemon.id));
      } else if (!_integrityChecked) {
        unawaited(_verifyIntegrityIfOnline());
      }
    });

    final theme = Theme.of(context);
    final detailAsync = ref.watch(pokemonDetailProvider(widget.pokemon.id));
    final detailData = detailAsync.value;
    // Lee siempre la versión reactiva de la base local cuando está disponible
    // para reflejar restauraciones en vivo (PA-16).
    final pokemon = detailData?.pokemon ?? widget.pokemon;
    final activeForm = _resolveActiveForm(detailData);

    final normalImageUrl =
        activeForm?.imageUrl ??
        detailData?.pokemon.imageUrl ??
        pokemon.imageUrl;
    final shinyImageUrl =
        activeForm?.shinyImageUrl ?? detailData?.shinyImageUrl;
    final hasShiny = shinyImageUrl != null && shinyImageUrl.isNotEmpty;
    final displayImageUrl = (_showShiny && hasShiny)
        ? shinyImageUrl
        : normalImageUrl;

    final displayTypes = (activeForm != null && activeForm.types.isNotEmpty)
        ? activeForm.types
        : pokemon.types;

    final typeColor = displayTypes.isEmpty
        ? Colors.grey
        : pokemonTypeColor(displayTypes.first);
    final headerBackground = Color.alphaBlend(
      typeColor.withValues(alpha: 0.25),
      theme.colorScheme.surface,
    );

    final name = formatPokemonSlug(pokemon.name);
    final activeDisplayName = activeForm != null
        ? formatPokemonSlug(activeForm.name)
        : name;
    final isFavorite =
        ref.watch(favoriteIdsProvider).value?.contains(pokemon.id) ?? false;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: headerBackground,
        title: Text(name),
        actions: [
          IconButton(
            tooltip: detailData != null
                ? 'Exportar a PNG'
                : 'Descarga el detalle para exportar',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: detailData == null
                ? null
                : () => showPokemonShareCardSheet(
                    context,
                    detail: detailData,
                    displayName: activeDisplayName,
                    displayTypes: displayTypes,
                    imageUrl: displayImageUrl,
                    isShiny: _showShiny && hasShiny,
                    isFavorite: isFavorite,
                  ),
            icon: const Icon(Icons.share),
          ),
          FavoriteButton(pokemonId: pokemon.id),
        ],
      ),
      body: Column(
        children: [
          const LocalDataStatusBanner(),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  decoration: BoxDecoration(
                    color: headerBackground,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Center(
                        child: Semantics(
                          image: true,
                          label: 'Ilustración de $activeDisplayName',
                          child: Hero(
                            tag: 'pokemon-${pokemon.id}',
                            child: PokemonImage(
                              imageUrl: displayImageUrl,
                              size: 180,
                            ),
                          ),
                        ),
                      ),
                      if (hasShiny) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: Semantics(
                            button: true,
                            toggled: _showShiny,
                            label: _showShiny
                                ? 'Mostrando versión shiny, tocar para ver versión normal'
                                : 'Mostrando versión normal, tocar para ver versión shiny',
                            child: _showShiny
                                ? FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    onPressed: () =>
                                        setState(() => _showShiny = false),
                                    icon: const Icon(Icons.auto_awesome),
                                    label: const Text('Shiny'),
                                  )
                                : OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    onPressed: () =>
                                        setState(() => _showShiny = true),
                                    icon: const Icon(
                                      Icons.auto_awesome_outlined,
                                    ),
                                    label: const Text('Ver shiny'),
                                  ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        formatDexNumber(pokemon.dexNumber),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (displayTypes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final type in displayTypes)
                              PokemonTypeChip(type: type),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (detailData != null &&
                          detailData.forms.length > 1) ...[
                        _FormsSelector(
                          forms: detailData.forms,
                          selectedName: activeForm?.name,
                          onSelected: (formName) =>
                              setState(() => _selectedFormName = formName),
                        ),
                        const SizedBox(height: 16),
                      ],
                      switch (detailAsync) {
                        AsyncData(:final value?) => _DetailBody(
                          detail: value,
                          moves:
                              (activeForm != null &&
                                  activeForm.moves.isNotEmpty)
                              ? activeForm.moves
                              : value.moves,
                        ),
                        AsyncError(:final error) => CatalogMessage(
                          icon: Icons.error_outline,
                          title: 'No se pudo leer el detalle',
                          message: error is Failure
                              ? error.message
                              : 'Inténtalo de nuevo más tarde.',
                          onRetry: () =>
                              ref.invalidate(pokemonDetailProvider(pokemon.id)),
                        ),
                        AsyncData() => CatalogMessage(
                          icon: Icons.cloud_download,
                          title: 'Detalle no disponible',
                          message:
                              'Aún no se ha descargado. Conéctate para verlo.',
                          onRetry: () =>
                              ref.invalidate(pokemonDetailProvider(pokemon.id)),
                        ),
                        _ => const Center(child: CircularProgressIndicator()),
                      },
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PokemonForm? _resolveActiveForm(PokemonDetail? detail) {
    final forms = detail?.forms;
    if (forms == null || forms.isEmpty) return null;

    if (_selectedFormName != null) {
      for (final form in forms) {
        if (form.name == _selectedFormName) return form;
      }
    }
    for (final form in forms) {
      if (form.isDefault) return form;
    }
    return forms.first;
  }
}

/// Selector de variantes/formas de la especie (RF-DET-08).
class _FormsSelector extends StatelessWidget {
  const _FormsSelector({
    required this.forms,
    required this.selectedName,
    required this.onSelected,
  });

  final List<PokemonForm> forms;
  final String? selectedName;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Formas', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final form in forms)
              ChoiceChip(
                label: Text(formatPokemonSlug(form.name)),
                selected: form.name == selectedName,
                onSelected: (_) => onSelected(form.name),
              ),
          ],
        ),
      ],
    );
  }
}

/// Secciones del detalle: estadísticas, habilidades, evoluciones, metadatos y
/// matchups.
class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail, required this.moves});

  final PokemonDetail detail;
  final List<PokemonMove> moves;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatsSection(stats: detail.stats, total: detail.baseTotal),
        const SizedBox(height: 24),
        AbilitiesSection(abilities: detail.abilities),
        const SizedBox(height: 24),
        EvolutionsSection(evolutions: detail.evolutions),
        const SizedBox(height: 24),
        MetadataSection(
          heightM: detail.heightM,
          weightKg: detail.weightKg,
          eggGroups: detail.eggGroups,
        ),
        const SizedBox(height: 24),
        TypeMatchupsSection(matchups: detail.typeMatchups),
        const SizedBox(height: 24),
        MovesSection(moves: moves),
      ],
    );
  }
}

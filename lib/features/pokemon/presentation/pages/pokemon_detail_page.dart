import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../providers/favorites_provider.dart';
import '../providers/pokemon_detail_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;
    final detailAsync = ref.watch(pokemonDetailProvider(pokemon.id));
    final detailData = detailAsync.value;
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
        : (detailData != null && detailData.pokemon.types.isNotEmpty)
        ? detailData.pokemon.types
        : pokemon.types;

    final name = formatPokemonSlug(pokemon.name);
    final activeDisplayName = activeForm != null
        ? formatPokemonSlug(activeForm.name)
        : name;
    final isFavorite =
        ref.watch(favoriteIdsProvider).value?.contains(pokemon.id) ?? false;

    return Scaffold(
      appBar: AppBar(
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Hero(
              tag: 'pokemon-${pokemon.id}',
              child: PokemonImage(imageUrl: displayImageUrl, size: 180),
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
                        onPressed: () => setState(() => _showShiny = false),
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Shiny'),
                      )
                    : OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () => setState(() => _showShiny = true),
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: const Text('Ver shiny'),
                      ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            formatDexNumber(pokemon.dexNumber),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (displayTypes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in displayTypes) PokemonTypeChip(type: type),
              ],
            ),
          ],
          if (detailData != null && detailData.forms.length > 1) ...[
            const SizedBox(height: 16),
            _FormsSelector(
              forms: detailData.forms,
              selectedName: activeForm?.name,
              onSelected: (formName) =>
                  setState(() => _selectedFormName = formName),
            ),
          ],
          const SizedBox(height: 16),
          switch (detailAsync) {
            AsyncData(:final value?) => _DetailBody(detail: value),
            AsyncError(:final error) => CatalogMessage(
              icon: Icons.error_outline,
              title: 'No se pudo leer el detalle',
              message: error is Failure
                  ? error.message
                  : 'Inténtalo de nuevo más tarde.',
              onRetry: () => ref.invalidate(pokemonDetailProvider(pokemon.id)),
            ),
            AsyncData() => const CatalogMessage(
              icon: Icons.cloud_download,
              title: 'Detalle no disponible',
              message: 'Aún no se ha descargado. Conéctate para verlo.',
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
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
  const _DetailBody({required this.detail});

  final PokemonDetail detail;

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
        MovesSection(moves: detail.moves),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../providers/pokemon_detail_provider.dart';
import '../widgets/catalog_message.dart';
import '../widgets/detail/abilities_section.dart';
import '../widgets/detail/evolutions_section.dart';
import '../widgets/detail/metadata_section.dart';
import '../widgets/detail/stats_section.dart';
import '../widgets/detail/type_matchups_section.dart';
import '../widgets/favorite_button.dart';
import '../widgets/pokemon_image.dart';
import '../widgets/pokemon_type_chip.dart';

/// Pantalla de detalle. Muestra la cabecera al instante con los datos de la
/// lista y espera la información completa de la base local.
class PokemonDetailPage extends ConsumerWidget {
  const PokemonDetailPage({super.key, required this.pokemon});

  final Pokemon pokemon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(pokemonDetailProvider(pokemon.id));
    final name = pokemon.name.isEmpty
        ? pokemon.name
        : pokemon.name[0].toUpperCase() + pokemon.name.substring(1);

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [FavoriteButton(pokemonId: pokemon.id)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Hero(
              tag: 'pokemon-${pokemon.id}',
              child: PokemonImage(imageUrl: pokemon.imageUrl, size: 180),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '#${pokemon.dexNumber.toString().padLeft(4, '0')}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (pokemon.types.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in pokemon.types) PokemonTypeChip(type: type),
              ],
            ),
          ],
          const SizedBox(height: 16),
          switch (detail) {
            AsyncData(:final value?) => _DetailBody(detail: value),
            AsyncError() => const CatalogMessage(
              icon: Icons.error_outline,
              title: 'No se pudo leer el detalle',
              message: 'Inténtalo de nuevo más tarde.',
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
}

/// Secciones del detalle. Se irán añadiendo una por una (estadísticas,
/// habilidades, evoluciones, metadatos y matchups).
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
      ],
    );
  }
}

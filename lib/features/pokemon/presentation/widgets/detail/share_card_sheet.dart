import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/share/pokemon_card_sharer.dart';
import '../../../domain/entities/pokemon_detail.dart';
import 'pokemon_share_card.dart';

/// Abre la hoja modal «Exportar a PNG» con vista previa de la tarjeta
/// infográfica y botón para compartir la imagen generada (`RF-COM-01`,
/// `RF-DET-10`).
Future<void> showPokemonShareCardSheet(
  BuildContext context, {
  required PokemonDetail detail,
  required String displayName,
  required List<String> displayTypes,
  required String? imageUrl,
  required bool isShiny,
  required bool isFavorite,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ShareCardSheet(
      detail: detail,
      displayName: displayName,
      displayTypes: displayTypes,
      imageUrl: imageUrl,
      isShiny: isShiny,
      isFavorite: isFavorite,
    ),
  );
}

class _ShareCardSheet extends ConsumerStatefulWidget {
  const _ShareCardSheet({
    required this.detail,
    required this.displayName,
    required this.displayTypes,
    required this.imageUrl,
    required this.isShiny,
    required this.isFavorite,
  });

  final PokemonDetail detail;
  final String displayName;
  final List<String> displayTypes;
  final String? imageUrl;
  final bool isShiny;
  final bool isFavorite;

  @override
  ConsumerState<_ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends ConsumerState<_ShareCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _exporting = false;

  Future<void> _exportAndShare() async {
    if (_exporting) return;
    setState(() => _exporting = true);

    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('No se pudo capturar la tarjeta.');
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      if (byteData == null) {
        throw StateError('No se pudieron generar los bytes PNG.');
      }

      final bytes = byteData.buffer.asUint8List();
      final slug = widget.detail.pokemon.name.toLowerCase().replaceAll(
        ' ',
        '-',
      );
      await ref
          .read(pokemonCardSharerProvider)
          .sharePng(
            bytes: bytes,
            fileName: '$slug.png',
            text: '${widget.displayName} — Pokédex Offline-First',
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la tarjeta en este momento.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Exportar a PNG',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: PokemonShareCard(
                        detail: widget.detail,
                        displayName: widget.displayName,
                        displayTypes: widget.displayTypes,
                        imageUrl: widget.imageUrl,
                        isShiny: widget.isShiny,
                        isFavorite: widget.isFavorite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(200, 52),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _exporting ? null : _exportAndShare,
                  icon: _exporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share),
                  label: const Text('Compartir PNG'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

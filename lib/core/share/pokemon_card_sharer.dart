import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Contrato para compartir la tarjeta infográfica generada en PNG (`RF-COM-01`).
///
/// Permite reemplazar `share_plus` por un doble en pruebas de widgets.
abstract class PokemonCardSharer {
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
    required String text,
  });
}

/// Implementación real usando `share_plus` directo desde bytes en memoria.
class SharePlusCardSharer implements PokemonCardSharer {
  const SharePlusCardSharer();

  @override
  Future<void> sharePng({
    required Uint8List bytes,
    required String fileName,
    required String text,
  }) async {
    final file = XFile.fromData(bytes, mimeType: 'image/png', name: fileName);
    await SharePlus.instance.share(ShareParams(files: [file], text: text));
  }
}

final pokemonCardSharerProvider = Provider<PokemonCardSharer>((ref) {
  return const SharePlusCardSharer();
});

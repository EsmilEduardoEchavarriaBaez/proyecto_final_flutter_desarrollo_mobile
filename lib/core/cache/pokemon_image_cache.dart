import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Política explícita de caché de imágenes en disco (`PS-08`, `OF-08`, `PA-10`).
///
/// - Límite acotado de [maxCacheObjects] archivos para controlar el espacio.
/// - Vigencia de [stalePeriod] antes de purgar imágenes antiguas.
class PokemonImageCacheManager extends CacheManager {
  PokemonImageCacheManager._()
    : super(
        Config(
          cacheKey,
          stalePeriod: stalePeriod,
          maxNrOfCacheObjects: maxCacheObjects,
        ),
      );

  static const String cacheKey = 'pokedex_images';
  static const Duration stalePeriod = Duration(days: 30);
  static const int maxCacheObjects = 300;

  static PokemonImageCacheManager? _instance;
  static PokemonImageCacheManager get instance =>
      _instance ??= PokemonImageCacheManager._();
}

/// Contrato para precargar y limpiar la caché de imágenes sin acoplar las
/// pantallas ni las pruebas al sistema de archivos.
abstract class ImageCacheService {
  Future<void> prefetchUrls(Iterable<String> urls);
  Future<bool> isCached(String url);
  Future<void> clear();
}

/// Implementación por defecto respaldada por [PokemonImageCacheManager].
class DefaultImageCacheService implements ImageCacheService {
  DefaultImageCacheService({
    this.cacheManager,
    this.maxPrefetchBudget = PokemonImageCacheManager.maxCacheObjects,
    this.maxConcurrent = 4,
  });

  final BaseCacheManager? cacheManager;
  final int maxPrefetchBudget;
  final int maxConcurrent;
  final Set<String> _prefetchedUrls = {};

  BaseCacheManager get _manager =>
      cacheManager ?? PokemonImageCacheManager.instance;

  /// Precarga en disco las imágenes recibidas en lotes pequeños para que estén
  /// disponibles sin conexión aunque el usuario aún no haya hecho scroll
  /// (`PA-03`, `PA-10`). Los errores individuales se ignoran para nunca
  /// interrumpir la sincronización.
  @override
  Future<void> prefetchUrls(Iterable<String> urls) async {
    final pending = <String>[];
    for (final url in urls) {
      if (_prefetchedUrls.length >= maxPrefetchBudget) break;
      if (url.isEmpty || !_prefetchedUrls.add(url)) continue;
      pending.add(url);
    }
    if (pending.isEmpty) return;

    for (var i = 0; i < pending.length; i += maxConcurrent) {
      final end = (i + maxConcurrent).clamp(0, pending.length);
      final batch = pending.sublist(i, end);
      await Future.wait([
        for (final url in batch)
          _manager.downloadFile(url).then<void>((_) {}, onError: (_) {}),
      ]);
    }
  }

  /// Indica si la imagen ya está almacenada en disco (útil para priorizar
  /// siluetas con imagen disponible al jugar trivia offline en PA-11).
  @override
  Future<bool> isCached(String url) async {
    if (url.isEmpty) return false;
    try {
      return (await _manager.getFileFromCache(url)) != null;
    } catch (_) {
      return false;
    }
  }

  /// Limpia la caché de imágenes en disco y en memoria (`PS-08`).
  @override
  Future<void> clear() async {
    _prefetchedUrls.clear();
    await _manager.emptyCache();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }
}

final imageCacheServiceProvider = Provider<ImageCacheService>((ref) {
  return DefaultImageCacheService();
});

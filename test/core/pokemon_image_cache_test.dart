import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/cache/pokemon_image_cache.dart';

class _FakeCacheManager extends Fake implements BaseCacheManager {
  final List<String> downloaded = [];
  bool failNext = false;
  int emptyCacheCalls = 0;

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) async {
    downloaded.add(url);
    if (failNext) {
      failNext = false;
      throw Exception('network error');
    }
    throw UnimplementedError('ignored in prefetch');
  }

  @override
  Future<void> emptyCache() async {
    emptyCacheCalls++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la política de caché define límites explícitos (PS-08)', () {
    expect(PokemonImageCacheManager.cacheKey, 'pokedex_images');
    expect(PokemonImageCacheManager.maxCacheObjects, 300);
    expect(PokemonImageCacheManager.stalePeriod, const Duration(days: 30));
  });

  test(
    'prefetchUrls respeta el presupuesto máximo, evita duplicados e ignora errores',
    () async {
      final manager = _FakeCacheManager()..failNext = true;
      final service = DefaultImageCacheService(
        cacheManager: manager,
        maxPrefetchBudget: 2,
        maxConcurrent: 2,
      );

      await service.prefetchUrls([
        'https://example.com/1.png',
        'https://example.com/1.png',
        'https://example.com/2.png',
        'https://example.com/3.png',
      ]);

      expect(manager.downloaded, [
        'https://example.com/1.png',
        'https://example.com/2.png',
      ]);

      await service.clear();
      expect(manager.emptyCacheCalls, 1);

      // Después de limpiar se puede volver a precargar.
      await service.prefetchUrls(['https://example.com/1.png']);
      expect(manager.downloaded, hasLength(3));
    },
  );
}

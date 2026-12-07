import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/app/app_settings_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/cache/pokemon_image_cache.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/api_health_provider.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/connectivity/connectivity_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/pokemon_dependencies.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/l10n/l10n.dart';

import '../../helpers/fake_api_health_checker.dart';
import '../../helpers/fake_connectivity_repository.dart';
import '../../helpers/fake_pokemon_repository.dart';
import '../../helpers/fake_sync_repository.dart';

class _FakeAppSettingsStore implements AppSettingsStore {
  AppSettings? stored;

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    stored = settings;
  }
}

class _FakeImageCacheService implements ImageCacheService {
  int clearCalls = 0;

  @override
  Future<void> clear() async => clearCalls++;

  @override
  Future<void> prefetchUrls(Iterable<String> urls) async {}

  @override
  Future<bool> isCached(String url) async => false;
}

void main() {
  testWidgets('permite cambiar tema e idioma y guarda las preferencias', (
    tester,
  ) async {
    final store = _FakeAppSettingsStore();
    final imageCache = _FakeImageCacheService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsStoreProvider.overrideWithValue(store),
          imageCacheServiceProvider.overrideWithValue(imageCache),
          pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
          connectivityRepositoryProvider.overrideWithValue(
            FakeConnectivityRepository(),
          ),
          apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
          syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Oscuro'));
    await tester.pump();
    expect(store.stored?.themeMode, ThemeMode.dark);

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(store.stored?.localeCode, 'en');

    await tester.tap(find.text('Limpiar caché de imágenes'));
    await tester.pump();
    expect(imageCache.clearCalls, 1);
    expect(find.text('Caché de imágenes limpiada.'), findsOneWidget);
  });

  testWidgets('soporta escalado de texto al 200 % sin desbordarse', (
    tester,
  ) async {
    final store = _FakeAppSettingsStore();
    final imageCache = _FakeImageCacheService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsStoreProvider.overrideWithValue(store),
          imageCacheServiceProvider.overrideWithValue(imageCache),
          pokemonRepositoryProvider.overrideWithValue(FakePokemonRepository()),
          connectivityRepositoryProvider.overrideWithValue(
            FakeConnectivityRepository(),
          ),
          apiHealthCheckerProvider.overrideWithValue(FakeApiHealthChecker()),
          syncRepositoryProvider.overrideWithValue(FakeSyncRepository()),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: SettingsPage(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Ajustes'), findsOneWidget);
  });
}

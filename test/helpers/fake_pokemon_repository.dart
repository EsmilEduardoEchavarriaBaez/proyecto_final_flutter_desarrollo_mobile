import 'dart:async';

import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/pokemon_repository.dart';

/// Repositorio falso para pruebas de presentación y de sincronización.
///
/// - Emite la lista que se le asigna con [setPokemon].
/// - Puede simular un fallo de sincronización con [syncError].
/// - Cuenta las llamadas a [syncCatalog] en [syncCalls].
class FakePokemonRepository implements PokemonRepository {
  FakePokemonRepository({List<Pokemon> stored = const []})
    : _pokemon = List.of(stored);

  List<Pokemon> _pokemon;
  final _controller = StreamController<List<Pokemon>>.broadcast();
  final Map<int, PokemonDetail> _details = {};

  /// Registro de llamadas a [syncCatalog]: guarda si se forzó o no.
  final List<bool> syncCalls = [];

  /// Si no es `null`, [syncCatalog] espera a que este completer se complete.
  Completer<void>? pendingSync;

  /// Si no es `null`, [syncCatalog] lanza este error.
  Object? syncError;

  /// Reemplaza el catálogo y avisa a los suscriptores.
  void setPokemon(List<Pokemon> pokemon) {
    _pokemon = List.of(pokemon);
    _controller.add(List.unmodifiable(_pokemon));
  }

  /// Guarda un detalle para que [watchDetail] lo devuelva.
  void setDetail(PokemonDetail detail) {
    _details[detail.pokemon.id] = detail;
  }

  /// Libera el stream. Llamar en `tearDown` de cada prueba.
  Future<void> dispose() => _controller.close();

  @override
  Stream<List<Pokemon>> watchPokemon(PokemonFilter filter) {
    return Stream.multi((controller) {
      controller.add(_applyFilter(_pokemon, filter));
      final subscription = _controller.stream.listen(
        (items) => controller.add(_applyFilter(items, filter)),
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Stream<PokemonDetail?> watchDetail(int id) {
    return Stream.multi((controller) {
      controller.add(_details[id]);
      controller.close();
    });
  }

  @override
  Future<void> syncCatalog({bool force = false}) async {
    syncCalls.add(force);
    await pendingSync?.future;
    final error = syncError;
    if (error != null) throw error;
  }

  @override
  Future<int> verifyCatalogIntegrity() async => 0;

  @override
  Future<int> countLocal() async => _pokemon.length;

  /// Aplica búsqueda por nombre y filtro por tipo, igual que el contrato.
  ///
  /// La generación no se filtra aquí: la entidad `Pokemon` no la contiene.
  List<Pokemon> _applyFilter(List<Pokemon> items, PokemonFilter filter) {
    final query = filter.nameQuery.trim().toLowerCase();

    final result = items.where((pokemon) {
      final matchesName =
          query.isEmpty || pokemon.name.toLowerCase().contains(query);
      final matchesType =
          filter.types.isEmpty || pokemon.types.any(filter.types.contains);
      return matchesName && matchesType;
    }).toList();

    switch (filter.sort) {
      case PokemonSort.number:
        result.sort((a, b) => a.dexNumber.compareTo(b.dexNumber));
      case PokemonSort.name:
        result.sort((a, b) => a.name.compareTo(b.name));
      case PokemonSort.baseTotal:
        // La entidad `Pokemon` no tiene total base; se mantiene el orden original.
        break;
    }

    return List.unmodifiable(result);
  }
}

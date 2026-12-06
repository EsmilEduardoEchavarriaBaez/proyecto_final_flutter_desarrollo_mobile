import 'dart:async';
import 'dart:math';

import 'package:proyecto_final_flutter_desarrollo_mobile/core/error/failures.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_detail_dto.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_dto.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/pokemon_remote_datasource.dart';

/// PokeAPI falsa con [total] Pokémon. Anota qué páginas se le piden y puede
/// simular que no hay conexión.
class FakeRemoteDataSource implements PokemonRemoteDataSource {
  FakeRemoteDataSource({this.total = 120});

  final int total;

  /// `offset` de cada página pedida, en orden.
  final List<int> requestedOffsets = [];

  /// Si no es `null`, las páginas a partir de este offset fallan.
  int? failFromOffset;

  /// Detalles que devuelve [fetchDetail], por id.
  final Map<int, PokemonDetailDto> details = {};

  /// Tabla de tipos que devuelve [fetchTypeChart].
  TypeChartDto typeChart = const TypeChartDto(types: [], efficacies: []);

  /// Ids de cada detalle pedido, en orden.
  final List<int> requestedDetails = [];

  /// Cuántas veces se pidió la tabla de tipos.
  int typeChartRequests = 0;

  /// Si no es `null`, [fetchDetail] y [fetchTypeChart] fallan con este error.
  Failure? detailFailure;

  /// Si no es `null`, [fetchDetail] espera a que se complete antes de
  /// responder (para probar descargas simultáneas).
  Completer<void>? pendingDetail;

  @override
  Future<List<PokemonDto>> fetchPage({
    required int limit,
    required int offset,
  }) async {
    requestedOffsets.add(offset);

    final failFrom = failFromOffset;
    if (failFrom != null && offset >= failFrom) throw const NetworkFailure();

    final lastId = min(offset + limit, total);
    return [
      for (var id = offset + 1; id <= lastId; id++)
        PokemonDto(
          id: id,
          dexNumber: id,
          name: 'pokemon-$id',
          types: const [PokemonTypeDto(id: 1, name: 'normal')],
          imageUrl: null,
          baseTotal: 300 + id,
        ),
    ];
  }

  @override
  Future<PokemonDetailDto?> fetchDetail(int id) async {
    requestedDetails.add(id);
    await pendingDetail?.future;
    final failure = detailFailure;
    if (failure != null) throw failure;
    return details[id];
  }

  @override
  Future<TypeChartDto> fetchTypeChart() async {
    typeChartRequests++;
    final failure = detailFailure;
    if (failure != null) throw failure;
    return typeChart;
  }
}

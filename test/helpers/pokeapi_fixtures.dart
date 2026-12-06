import 'dart:convert';
import 'dart:io';

import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_detail_dto.dart';

/// Respuestas reales de PokeAPI guardadas en `test/fixtures/pokeapi/`.
///
/// Se obtuvieron con las mismas consultas que usa la app. La lista de
/// movimientos se recortó (los originales tienen más de mil) para que las
/// pruebas sean legibles; el resto está completo.
Map<String, dynamic> pokeapiFixture(String name) {
  final file = File('test/fixtures/pokeapi/$name');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

/// Detalle de `detail_<name>.json` ya convertido en DTO.
PokemonDetailDto detailFixture(String name) {
  final data = pokeapiFixture('detail_$name.json')['data'];
  final rows = data['pokemon'] as List<dynamic>;
  return PokemonDetailDto.fromJson(rows.first as Map<String, dynamic>);
}

/// Tabla de tipos de `type_chart.json` ya convertida en DTO.
TypeChartDto typeChartFixture() {
  final data = pokeapiFixture('type_chart.json')['data'];
  return TypeChartDto.fromJson(data as Map<String, dynamic>);
}

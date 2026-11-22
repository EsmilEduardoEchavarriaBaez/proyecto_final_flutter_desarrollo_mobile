import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/database/app_database.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/mappers/pokemon_mapper.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_dto.dart';

void main() {
  test('toUpsert convierte el DTO en un objeto upsert para la base local', () {
    const dto = PokemonDto(
      id: 1,
      dexNumber: 1,
      name: 'bulbasaur',
      types: [
        PokemonTypeDto(id: 12, name: 'grass'),
        PokemonTypeDto(id: 4, name: 'poison'),
      ],
      imageUrl: 'https://img.test/1.png',
    );

    final upsert = PokemonMapper.toUpsert(dto);

    expect(upsert.pokemon.id.value, 1);
    expect(upsert.pokemon.dexNumber.value, 1);
    expect(upsert.pokemon.name.value, 'bulbasaur');
    expect(upsert.types, [(id: 12, name: 'grass'), (id: 4, name: 'poison')]);
    expect(upsert.pokemon.imageUrl.value, 'https://img.test/1.png');
  });

  test('toEntity convierte la fila y sus tipos en la entidad del dominio', () {
    final row = PokemonRow(
      id: 6,
      dexNumber: 6,
      name: 'charizard',
      generation: 1,
      baseTotal: 534,
      heightDm: 17,
      weightHg: 905,
      imageUrl: null,
      updatedAt: DateTime(2026, 11, 9),
    );

    final pokemon = PokemonMapper.toEntity(row, ['fire', 'flying']);

    expect(pokemon.id, 6);
    expect(pokemon.dexNumber, 6);
    expect(pokemon.name, 'charizard');
    expect(pokemon.types, ['fire', 'flying']);
    expect(pokemon.imageUrl, isNull);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/data/remote/dto/pokemon_dto.dart';

/// Un elemento de la respuesta de `PokemonPage`, con la forma del esquema
/// v1beta2 y las URLs de imagen que devuelve `sprites(path: ...)`.
Map<String, dynamic> bulbasaurJson({Map<String, dynamic>? sprites}) {
  return {
    'id': 1,
    'name': 'bulbasaur',
    'pokemon_species_id': 1,
    'height': 7,
    'weight': 69,
    'pokemonstats': [
      for (final value in [45, 49, 49, 65, 65, 45]) {'base_stat': value},
    ],
    'pokemontypes': [
      {
        'slot': 1,
        'type': {'id': 12, 'name': 'grass'},
      },
      {
        'slot': 2,
        'type': {'id': 4, 'name': 'poison'},
      },
    ],
    'pokemonsprites': [
      sprites ??
          {
            'artwork': 'https://img.test/artwork/1.png',
            'artworkShiny': 'https://img.test/artwork/shiny/1.png',
            'front': 'https://img.test/sprite/1.png',
            'frontShiny': 'https://img.test/sprite/shiny/1.png',
          },
    ],
  };
}

void main() {
  test('lee id, número, nombre y tipos en orden', () {
    final dto = PokemonDto.fromJson(bulbasaurJson());

    expect(dto.id, 1);
    expect(dto.dexNumber, 1);
    expect(dto.name, 'bulbasaur');
    expect(dto.types.map((t) => t.name).toList(), ['grass', 'poison']);
    expect(dto.types.map((t) => t.id).toList(), [12, 4]);
  });

  test('lee altura, peso y el total de las estadísticas', () {
    final dto = PokemonDto.fromJson(bulbasaurJson());

    expect(dto.heightDm, 7);
    expect(dto.weightHg, 69);
    expect(dto.baseTotal, 318);
  });

  test('prefiere la ilustración oficial como imagen', () {
    final dto = PokemonDto.fromJson(bulbasaurJson());

    expect(dto.imageUrl, 'https://img.test/artwork/1.png');
  });

  test('usa el sprite frontal si no hay ilustración oficial', () {
    final dto = PokemonDto.fromJson(
      bulbasaurJson(
        sprites: {'artwork': null, 'front': 'https://img.test/sprite/1.png'},
      ),
    );

    expect(dto.imageUrl, 'https://img.test/sprite/1.png');
  });

  test('la imagen es null si PokeAPI no envía sprites', () {
    final json = bulbasaurJson()..['pokemonsprites'] = <dynamic>[];

    expect(PokemonDto.fromJson(json).imageUrl, isNull);
  });

  test('SpritesDto elige la versión shiny con el mismo respaldo', () {
    final sprites = SpritesDto.fromJson([
      {'artworkShiny': null, 'frontShiny': 'https://img.test/sprite/shiny.png'},
    ]);

    expect(sprites.shinyImageUrl, 'https://img.test/sprite/shiny.png');
  });
}

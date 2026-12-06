import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon.dart';

/// Datos con el mismo formato que llega de PokeAPI: nombre en minúscula y
/// tipos con el nombre de la API. La interfaz traduce los tipos con
/// `pokemonTypeLabel`.
const bulbasaur = Pokemon(
  id: 1,
  dexNumber: 1,
  name: 'bulbasaur',
  types: ['grass', 'poison'],
);

const charmander = Pokemon(
  id: 4,
  dexNumber: 4,
  name: 'charmander',
  types: ['fire'],
);

const venusaur = Pokemon(
  id: 3,
  dexNumber: 3,
  name: 'venusaur',
  types: ['grass', 'poison'],
);

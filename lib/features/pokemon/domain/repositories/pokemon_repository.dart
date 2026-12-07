import '../entities/pokemon.dart';
import '../entities/pokemon_detail.dart';
import '../entities/pokemon_filter.dart';

abstract class PokemonRepository {
  Stream<List<Pokemon>> watchPokemon(PokemonFilter filter);
  Stream<PokemonDetail?> watchDetail(int id);
  Future<void> syncCatalog({bool force = false});
  Future<int> verifyCatalogIntegrity();
  Future<bool> verifyPokemonIntegrity(int id);
  Future<int> countLocal();
}

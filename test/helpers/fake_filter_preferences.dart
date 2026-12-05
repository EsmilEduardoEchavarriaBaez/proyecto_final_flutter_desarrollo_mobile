import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/entities/pokemon_filter.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/features/pokemon/domain/repositories/filter_preferences.dart';

class FakeFilterPreferences implements FilterPreferences {
  FakeFilterPreferences({this.stored});

  PokemonFilter? stored;

  @override
  Future<PokemonFilter?> load() async => stored;

  @override
  Future<void> save(PokemonFilter filter) async => stored = filter;
}

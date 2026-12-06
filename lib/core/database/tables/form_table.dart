import 'package:drift/drift.dart';
import 'pokemon_table.dart';

/// Variantes de una especie (formas regionales, megaevoluciones...), guardadas
/// bajo el Pokémon por defecto de la especie (RF-DET-08).
///
/// `id` es el id de la variante en PokeAPI (por ejemplo, 10103 para
/// vulpix-alola); la forma por defecto usa el mismo id que el Pokémon.
@DataClassName('FormRow')
class FormTable extends Table {
  IntColumn get id => integer()();
  IntColumn get pokemonId =>
      integer().references(PokemonTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get imageUrl => text().nullable()();

  /// Imagen shiny (RF-DET-09). Agregada en el esquema v3.
  TextColumn get shinyImageUrl => text().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

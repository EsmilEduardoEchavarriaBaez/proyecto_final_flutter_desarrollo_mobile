import 'package:drift/drift.dart';

import 'form_table.dart';
import 'move_table.dart';

/// Movimientos propios de cada variante/forma no por defecto (RF-DET-08).
///
/// La forma por defecto reutiliza `pokemon_move_table` para no duplicar filas.
@DataClassName('FormMoveRow')
@TableIndex(name: 'idx_form_move_version', columns: {#formId, #versionGroup})
class FormMoveTable extends Table {
  IntColumn get formId =>
      integer().references(FormTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get moveId => integer().references(MoveTable, #id)();
  TextColumn get versionGroup => text()();
  TextColumn get learnMethod => text()();
  IntColumn get levelLearned => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {
    formId,
    moveId,
    versionGroup,
    learnMethod,
  };
}

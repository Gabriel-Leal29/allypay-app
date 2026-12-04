import "package:drift/drift.dart";

import "package:allypay_app/database/tables/grupos_table.dart";

@DataClassName("LembreteLinha")
class Lembretes extends Table {
  IntColumn get grupoLocal => integer().references(Grupos, #idLocal, onDelete: KeyAction.cascade)();
  IntColumn get devedorId => integer()();
  DateTimeColumn get enviadoEm => dateTime()();

  // Só o último envio interessa: o histórico fica no servidor, que é quem
  // manda no limite.
  @override
  Set<Column> get primaryKey => {grupoLocal, devedorId};
}

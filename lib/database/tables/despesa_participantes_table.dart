import 'package:drift/drift.dart';

import 'package:allypay_app/database/tables/despesas_table.dart';

@DataClassName('DespesaParticipanteLinha')
class DespesaParticipantes extends Table {
  IntColumn get idDespesaLocal => integer().references(Despesas, #idLocal, onDelete: KeyAction.cascade)();
  IntColumn get usuarioId => integer()();

  @override
  Set<Column> get primaryKey => {idDespesaLocal, usuarioId};
}

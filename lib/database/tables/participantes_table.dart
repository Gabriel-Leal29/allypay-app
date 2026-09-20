import "package:drift/drift.dart";

import "package:allypay_app/database/tables/grupos_table.dart";

@DataClassName("ParticipanteLinha")
class Participantes extends Table {
  IntColumn get grupoLocal => integer().references(Grupos, #idLocal, onDelete: KeyAction.cascade)();
  IntColumn get usuarioId => integer()();
  TextColumn get nome => text()();
  // URL assinada da foto
  TextColumn get fotoUrl => text().nullable()();
  BoolColumn get ativo => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {grupoLocal, usuarioId};
}
